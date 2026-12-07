"""Payment gateway adapters.

The rest of the system only talks to `PaymentGateway`. Plugging in the chosen
Tanzanian aggregator (see docs/PAYMENTS.md) means writing one subclass and
setting PAYMENT_GATEWAY; nothing in subscriptions or the API changes.
"""

import hashlib
import hmac
import json
import logging
from dataclasses import dataclass, field

import requests
from django.conf import settings
from django.core.cache import cache

log = logging.getLogger(__name__)


@dataclass
class GatewayResult:
    status: str  # "pending", "success" or "failed"
    gateway_reference: str = ""
    amount: object = None
    message: str = ""
    raw: dict = field(default_factory=dict)


class CallbackRejected(Exception):
    pass


class PaymentGateway:
    name = "base"

    def initiate(self, transaction) -> GatewayResult:
        """Send a USSD push / STK prompt to the customer's phone."""
        raise NotImplementedError

    def check_status(self, transaction) -> GatewayResult:
        """Ask the gateway directly what happened. Never trust the phone app's word."""
        raise NotImplementedError

    def parse_callback(self, request) -> tuple[str, GatewayResult]:
        """Verify the callback is genuinely from the gateway; return (our reference, result)."""
        raise NotImplementedError


class SandboxGateway(PaymentGateway):
    """Simulated gateway for development and tests. Refused in production by settings.

    Phone numbers ending in 0000 fail; every other number succeeds when checked.
    """

    name = "sandbox"

    def initiate(self, transaction):
        return GatewayResult(
            status="pending",
            gateway_reference=f"SBX-{transaction.reference}",
            message="Sandbox: prompt sent.",
        )

    def check_status(self, transaction):
        if transaction.phone.endswith("0000"):
            return GatewayResult(status="failed", gateway_reference=transaction.gateway_reference,
                                 message="Sandbox: customer declined.")
        return GatewayResult(status="success", gateway_reference=transaction.gateway_reference,
                             amount=transaction.amount, message="Sandbox: paid.")

    def parse_callback(self, request):
        secret = settings.PAYMENT_CALLBACK_SECRET
        signature = request.headers.get("X-Signature", "")
        expected = hmac.new(secret.encode(), request.body, hashlib.sha256).hexdigest() if secret else ""
        if not secret or not hmac.compare_digest(signature, expected):
            raise CallbackRejected("Bad signature.")
        data = json.loads(request.body)
        return data["reference"], GatewayResult(
            status=data["status"],
            gateway_reference=data.get("gateway_reference", ""),
            amount=data.get("amount"),
            message=data.get("message", ""),
            raw=data,
        )


class PesapalGateway(PaymentGateway):
    """Pesapal API 3.0: hosted checkout for M-Pesa, Mixx, Airtel Money, HaloPesa and cards.

    initiate() creates an order and returns Pesapal's checkout link in
    raw["redirect_url"]; our payment page shows it inside its own frame.
    Pesapal's notification (IPN) carries no signature, so it is only a hint:
    every result is read back from GetTransactionStatus before we act on it.
    """

    name = "pesapal"
    URLS = {"sandbox": "https://cybqa.pesapal.com/pesapalv3/api", "live": "https://pay.pesapal.com/v3/api"}
    TIMEOUT = 25

    def __init__(self):
        self.base = self.URLS.get(settings.PESAPAL_ENV, self.URLS["sandbox"])

    # -- plumbing ---------------------------------------------------------
    def _call(self, method, path, *, token=None, **kw):
        headers = {"Accept": "application/json", "Content-Type": "application/json"}
        if token:
            headers["Authorization"] = f"Bearer {token}"
        r = requests.request(method, self.base + path, headers=headers, timeout=self.TIMEOUT, **kw)
        r.raise_for_status()
        data = r.json()
        if isinstance(data, dict) and data.get("error"):
            raise RuntimeError(f"Pesapal: {data['error']}")
        return data

    def token(self):
        key = f"pesapal-token:{settings.PESAPAL_ENV}"
        token = cache.get(key)
        if not token:
            if not (settings.PESAPAL_CONSUMER_KEY and settings.PESAPAL_CONSUMER_SECRET):
                raise RuntimeError("PESAPAL_CONSUMER_KEY / PESAPAL_CONSUMER_SECRET are not set.")
            data = self._call("POST", "/Auth/RequestToken", json={
                "consumer_key": settings.PESAPAL_CONSUMER_KEY, "consumer_secret": settings.PESAPAL_CONSUMER_SECRET})
            token = data["token"]
            cache.set(key, token, 4 * 60)  # Pesapal tokens live 5 minutes
        return token

    def ipn_id(self, token):
        if settings.PESAPAL_IPN_ID:
            return settings.PESAPAL_IPN_ID
        url = settings.PUBLIC_BASE_URL.rstrip("/") + "/lipia/ipn/"
        key = f"pesapal-ipn:{settings.PESAPAL_ENV}:{url}"
        ipn = cache.get(key)
        if not ipn:
            data = self._call("POST", "/URLSetup/RegisterIPN", token=token,
                              json={"url": url, "ipn_notification_type": "GET"})
            ipn = data["ipn_id"]
            cache.set(key, ipn, 24 * 3600)
        return ipn

    # -- gateway ----------------------------------------------------------
    def initiate(self, transaction):
        token = self.token()
        user = transaction.user
        names = (user.full_name or "Msomaji").split(" ", 1)
        base = settings.PUBLIC_BASE_URL.rstrip("/")
        billing = {"first_name": names[0][:50], "last_name": (names[1] if len(names) > 1 else "")[:50], "country_code": "TZ"}
        if user.email:
            billing["email_address"] = user.email
        if transaction.phone or getattr(user, "phone", ""):
            billing["phone_number"] = transaction.phone or user.phone
        data = self._call("POST", "/Transactions/SubmitOrderRequest", token=token, json={
            "id": transaction.reference,
            "currency": transaction.currency,
            "amount": float(transaction.amount),
            "description": f"Kesha la Usiku: {transaction.item_name}"[:100],
            "callback_url": f"{base}/lipia/matokeo/",
            "cancellation_url": f"{base}/lipia/?ghairi={transaction.reference}",
            "notification_id": self.ipn_id(token),
            "billing_address": billing,
        })
        return GatewayResult(status="pending", gateway_reference=data["order_tracking_id"],
                             message="Pesapal order created.", raw=data)

    def check_status(self, transaction):
        if not transaction.gateway_reference:
            return GatewayResult(status="pending")
        data = self._call("GET", "/Transactions/GetTransactionStatus", token=self.token(),
                          params={"orderTrackingId": transaction.gateway_reference})
        code = data.get("status_code")
        status = {1: "success", 2: "failed", 3: "failed"}.get(code, "pending")
        message = data.get("description") or data.get("payment_status_description") or ""
        if code == 3:
            message = "Malipo yamerejeshwa (reversed)."
        return GatewayResult(status=status, gateway_reference=transaction.gateway_reference,
                             amount=data.get("amount") if status == "success" else None,
                             message=message or "", raw=data)

    def parse_callback(self, request):
        params = request.GET if request.method == "GET" else (request.POST or json.loads(request.body or b"{}"))
        reference = params["OrderMerchantReference"]
        tracking = params["OrderTrackingId"]
        from .models import Transaction  # here to avoid an import cycle
        txn = Transaction.objects.filter(reference=reference, gateway=self.name).first()
        if txn is None or txn.gateway_reference != tracking:
            raise CallbackRejected("Unknown Pesapal order.")
        return reference, self.check_status(txn)


GATEWAYS = {SandboxGateway.name: SandboxGateway, PesapalGateway.name: PesapalGateway}


def get_gateway(name=None) -> PaymentGateway:
    name = name or settings.PAYMENT_GATEWAY
    try:
        return GATEWAYS[name]()
    except KeyError as exc:
        raise RuntimeError(f"Unknown payment gateway '{name}'.") from exc
