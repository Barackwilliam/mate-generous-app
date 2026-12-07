"""A public web page for deleting an account without the app.

Google Play asks for a link where people can request deletion even after
uninstalling the app. It asks for the same password as the app does.
"""

from django.core.cache import cache
from django.shortcuts import render
from django.views.decorators.csrf import csrf_protect

from . import deletion, legal
from .serializers import LoginSerializer

ATTEMPTS_PER_HOUR = 10


@csrf_protect
def delete_account_page(request):
    state = {"done": False, "error": "", "identifier": ""}
    if request.method == "POST":
        ip = request.META.get("HTTP_X_FORWARDED_FOR", request.META.get("REMOTE_ADDR", "")).split(",")[0].strip()
        key = f"delete-account:{ip}"
        attempts = cache.get(key, 0)
        state["identifier"] = request.POST.get("identifier", "")[:150]
        if attempts >= ATTEMPTS_PER_HOUR:
            state["error"] = "Majaribio mengi mno. Jaribu tena baada ya saa moja."
        elif not request.POST.get("confirm"):
            state["error"] = "Tafadhali thibitisha kwa kuweka alama kwenye kisanduku."
        else:
            cache.set(key, attempts + 1, 3600)
            login = LoginSerializer(data={"identifier": state["identifier"], "password": request.POST.get("password", "")},
                                    context={"request": request})
            if not login.is_valid():
                state["error"] = "Email/namba ya simu au nenosiri si sahihi."
            else:
                try:
                    deletion.delete_account(login.validated_data["user"], via="web")
                    state["done"] = True
                except deletion.CannotDelete as e:
                    state["error"] = str(e)
    return render(request, "accounts/delete_account.html", state)


def privacy_page(request):
    lang = "en" if request.GET.get("lang") == "en" else "sw"
    return render(request, "accounts/privacy.html", {"lang": lang, "body": legal.privacy_html(lang), "updated": legal.UPDATED})
