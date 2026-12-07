"""The web payment page (/lipia/): sign in, choose a plan, pay through Pesapal.

Payment happens on the web, not inside the Android app, so the app stays
within Google Play's billing rules. Pesapal's own checkout is shown inside our
page; the result is always read back from Pesapal before a plan is activated.
"""

import logging

from django.contrib.auth import login, logout
from django.core.cache import cache
from django.http import JsonResponse
from django.shortcuts import get_object_or_404, redirect, render
from django.utils import timezone
from django.views.decorators.clickjacking import xframe_options_sameorigin
from django.views.decorators.csrf import csrf_exempt, csrf_protect
from django.views.decorators.http import require_POST

from apps.accounts.serializers import LoginSerializer
from apps.subscriptions.models import Plan, Subscription

from . import services
from .gateways import CallbackRejected, get_gateway
from .models import Transaction

log = logging.getLogger(__name__)
GATEWAY = "pesapal"
LOGIN_ATTEMPTS_PER_HOUR = 10
METHODS = ["M-Pesa", "Mixx by Yas", "Airtel Money", "HaloPesa", "Visa / Mastercard"]


def _ip(request):
    return request.META.get("HTTP_X_FORWARDED_FOR", request.META.get("REMOTE_ADDR", "")).split(",")[0].strip()


def _reader(request):
    user = request.user
    return user if user.is_authenticated and user.is_active else None


def _plans():
    plans = list(Plan.objects.filter(is_active=True, price__gt=0).order_by("order", "duration_days"))
    for p in plans:
        p.per_month = round(p.price * 30 / p.duration_days) if p.duration_days else p.price
    best = max(plans, key=lambda p: p.duration_days, default=None)
    if best is not None and len(plans) > 1:
        best.is_best = True
    return plans


def _current(user):
    return (Subscription.objects.filter(user=user, status=Subscription.Status.ACTIVE, expires_at__gt=timezone.now())
            .select_related("plan").order_by("-expires_at").first())


@csrf_protect
def pay_page(request):
    """Step 1 (sign in) and step 2 (choose a plan)."""
    ctx = {"error": "", "identifier": "", "methods": METHODS, "cancelled": bool(request.GET.get("ghairi"))}
    if request.method == "POST" and request.POST.get("action") == "login":
        key = f"pay-login:{_ip(request)}"
        attempts = cache.get(key, 0)
        ctx["identifier"] = request.POST.get("identifier", "")[:150]
        if attempts >= LOGIN_ATTEMPTS_PER_HOUR:
            ctx["error"] = "Majaribio mengi mno. Jaribu tena baada ya saa moja."
        else:
            cache.set(key, attempts + 1, 3600)
            form = LoginSerializer(data={"identifier": ctx["identifier"], "password": request.POST.get("password", "")},
                                   context={"request": request})
            if form.is_valid():
                login(request, form.validated_data["user"])
                return redirect("pay-page")
            ctx["error"] = "Email/namba ya simu au nenosiri si sahihi."

    user = _reader(request)
    ctx["user"] = user
    if user:
        ctx["plans"] = _plans()
        ctx["current"] = _current(user)
        ctx["first_name"] = (user.full_name or "").split(" ")[0]
    return render(request, "payments/pay.html", ctx)


@require_POST
@csrf_protect
def start(request):
    user = _reader(request)
    if not user:
        return redirect("pay-page")
    plan = get_object_or_404(Plan, pk=request.POST.get("plan"), is_active=True)
    try:
        txn = services.start_payment(user, plan=plan, phone=user.phone or "", gateway=GATEWAY)
    except services.PaymentError as exc:
        return render(request, "payments/pay.html", {"user": user, "plans": _plans(), "error": str(exc), "methods": METHODS})
    return redirect("pay-checkout", reference=txn.reference)


def checkout(request, reference):
    """Step 3: Pesapal's checkout inside our page, with a live status check."""
    user = _reader(request)
    if not user:
        return redirect("pay-page")
    txn = get_object_or_404(Transaction.objects.select_related("plan"), reference=reference, user=user, gateway=GATEWAY)
    if txn.status != Transaction.Status.PENDING:
        return redirect(f"/lipia/matokeo/?OrderMerchantReference={txn.reference}&OrderTrackingId={txn.gateway_reference}")
    return render(request, "payments/checkout.html", {"txn": txn, "user": user, "methods": METHODS})


def status(request, reference):
    user = _reader(request)
    if not user:
        return JsonResponse({"status": "unknown"}, status=403)
    txn = get_object_or_404(Transaction, reference=reference, user=user, gateway=GATEWAY)
    txn = services.refresh_status(txn)
    return JsonResponse({"status": txn.status})


@xframe_options_sameorigin  # Pesapal sends the customer here inside our own frame
def result(request):
    reference = request.GET.get("OrderMerchantReference", "")[:20]
    tracking = request.GET.get("OrderTrackingId", "")[:100]
    txn = Transaction.objects.select_related("plan").filter(
        reference=reference, gateway=GATEWAY, gateway_reference=tracking).first() if reference and tracking else None
    subscription = None
    if txn is not None:
        txn = services.refresh_status(txn)
        if txn.status == Transaction.Status.SUCCESS:
            subscription = Subscription.objects.filter(transaction=txn).first()
    return render(request, "payments/result.html", {"txn": txn, "subscription": subscription})


@csrf_exempt
def ipn(request):
    """Pesapal's server-to-server notice. It is only a hint: the status is fetched from Pesapal."""
    params = request.GET if request.method == "GET" else request.POST
    body = {"orderNotificationType": params.get("OrderNotificationType", "IPNCHANGE"),
            "orderTrackingId": params.get("OrderTrackingId", ""),
            "orderMerchantReference": params.get("OrderMerchantReference", "")}
    try:
        reference, outcome = get_gateway(GATEWAY).parse_callback(request)
        txn = Transaction.objects.get(reference=reference, gateway=GATEWAY)
        if outcome.status != "pending":
            services.apply_result(txn.pk, outcome, source="callback")
    except (CallbackRejected, KeyError, ValueError, Transaction.DoesNotExist):
        log.warning("Rejected Pesapal IPN %s", body)
        return JsonResponse({**body, "status": 500})
    except Exception:  # Pesapal unreachable: answer 500 so Pesapal retries
        log.exception("Pesapal IPN check failed")
        return JsonResponse({**body, "status": 500})
    return JsonResponse({**body, "status": 200})


def sign_out(request):
    logout(request)
    return redirect("pay-page")
