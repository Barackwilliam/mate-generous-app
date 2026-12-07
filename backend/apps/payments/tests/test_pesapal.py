from unittest import mock

from django.core.cache import cache
from django.test import TestCase, override_settings

from apps.catalog.tests import factories as f
from apps.payments.models import Transaction
from apps.subscriptions.models import Subscription

PESAPAL = dict(PESAPAL_ENV="sandbox", PESAPAL_CONSUMER_KEY="key", PESAPAL_CONSUMER_SECRET="secret",
               PESAPAL_IPN_ID="", PUBLIC_BASE_URL="https://kesha.example")
CHECKOUT = "https://cybqa.pesapal.com/pesapaliframe/PesapalIframe3/Index?OrderTrackingId=trk-1"


class FakePesapal:
    """Answers like Pesapal API 3.0; `status_code` is what GetTransactionStatus reports."""

    def __init__(self, status_code=0, amount=5000):
        self.status_code, self.amount, self.calls = status_code, amount, []

    def __call__(self, method, url, headers=None, json=None, params=None, timeout=None):
        path = url.split("/api", 1)[1]
        self.calls.append((method, path, json, params))
        if path == "/Auth/RequestToken":
            assert json == {"consumer_key": "key", "consumer_secret": "secret"}
            data = {"token": "tok", "expiryDate": "2026-12-07T10:00:00Z", "error": None, "status": "200"}
        elif path == "/URLSetup/RegisterIPN":
            assert json["url"] == "https://kesha.example/lipia/ipn/"
            data = {"ipn_id": "ipn-1", "error": None, "status": "200"}
        elif path == "/Transactions/SubmitOrderRequest":
            assert headers["Authorization"] == "Bearer tok"
            data = {"order_tracking_id": "trk-1", "merchant_reference": json["id"], "redirect_url": CHECKOUT,
                    "error": None, "status": "200"}
        elif path == "/Transactions/GetTransactionStatus":
            data = {"payment_method": "MpesaTZ", "amount": self.amount, "status_code": self.status_code,
                    "payment_status_description": {0: "INVALID", 1: "COMPLETED", 2: "FAILED", 3: "REVERSED"}[self.status_code],
                    "confirmation_code": "QWE123", "merchant_reference": "x", "currency": "TZS", "error": None, "status": "200"}
        else:
            raise AssertionError(path)
        response = mock.Mock()
        response.json.return_value = data
        response.raise_for_status.return_value = None
        return response


@override_settings(**PESAPAL)
class PesapalPageTests(TestCase):
    def setUp(self):
        cache.clear()
        self.reader = f.user(phone="0712345678")
        self.plan = f.plan(days=30, price=5000)
        self.fake = FakePesapal()
        patcher = mock.patch("apps.payments.gateways.requests.request", self.fake)
        patcher.start()
        self.addCleanup(patcher.stop)

    def sign_in(self):
        return self.client.post("/lipia/", {"action": "login", "identifier": self.reader.email, "password": "Imani-Thabiti-2026"})

    def start(self):
        self.sign_in()
        r = self.client.post("/lipia/anza/", {"plan": self.plan.pk})
        return r, Transaction.objects.get()

    def test_page_asks_to_sign_in_then_lists_plans(self):
        r = self.client.get("/lipia/")
        self.assertContains(r, "Ingia kwa akaunti yako")
        self.assertNotContains(r, self.plan.name)
        bad = self.client.post("/lipia/", {"action": "login", "identifier": self.reader.email, "password": "wrong"})
        self.assertContains(bad, "si sahihi")
        r = self.sign_in()
        self.assertRedirects(r, "/lipia/")
        r = self.client.get("/lipia/")
        self.assertContains(r, "Chagua mpango wako")
        self.assertContains(r, "5,000")

    def test_starting_opens_pesapal_checkout_inside_our_page(self):
        r, txn = self.start()
        self.assertRedirects(r, f"/lipia/{txn.reference}/")
        self.assertEqual((txn.gateway, txn.gateway_reference, txn.status), ("pesapal", "trk-1", "pending"))
        order = next(c[2] for c in self.fake.calls if c[1] == "/Transactions/SubmitOrderRequest")
        self.assertEqual(order["id"], txn.reference)
        self.assertEqual(order["amount"], 5000.0)
        self.assertEqual(order["notification_id"], "ipn-1")
        self.assertEqual(order["callback_url"], "https://kesha.example/lipia/matokeo/")
        page = self.client.get(f"/lipia/{txn.reference}/")
        self.assertContains(page, f'src="{CHECKOUT.replace("&", "&amp;")}"')

    def test_ipn_is_checked_with_pesapal_before_activating(self):
        _, txn = self.start()
        self.fake.status_code = 1
        r = self.client.get("/lipia/ipn/", {"OrderTrackingId": "trk-1", "OrderMerchantReference": txn.reference,
                                            "OrderNotificationType": "IPNCHANGE"})
        self.assertEqual(r.json()["status"], 200)
        txn.refresh_from_db()
        self.assertEqual(txn.status, "success")
        self.assertEqual(txn.payment_method, "MpesaTZ")
        self.assertEqual(Subscription.objects.filter(user=self.reader).count(), 1)
        # Pesapal repeats notifications: still one subscription.
        self.client.get("/lipia/ipn/", {"OrderTrackingId": "trk-1", "OrderMerchantReference": txn.reference})
        self.assertEqual(Subscription.objects.count(), 1)

    def test_forged_ipn_is_refused(self):
        _, txn = self.start()
        r = self.client.get("/lipia/ipn/", {"OrderTrackingId": "someone-else", "OrderMerchantReference": txn.reference})
        self.assertEqual(r.json()["status"], 500)
        self.fake.status_code = 0  # Pesapal says not paid: an IPN alone changes nothing
        self.client.get("/lipia/ipn/", {"OrderTrackingId": "trk-1", "OrderMerchantReference": txn.reference})
        txn.refresh_from_db()
        self.assertEqual(txn.status, "pending")
        self.assertFalse(Subscription.objects.exists())

    def test_wrong_amount_is_not_accepted(self):
        _, txn = self.start()
        self.fake.status_code, self.fake.amount = 1, 50
        self.client.get("/lipia/ipn/", {"OrderTrackingId": "trk-1", "OrderMerchantReference": txn.reference})
        txn.refresh_from_db()
        self.assertEqual(txn.status, "failed")
        self.assertFalse(Subscription.objects.exists())

    def test_result_page_and_status_poll(self):
        _, txn = self.start()
        self.assertEqual(self.client.get(f"/lipia/{txn.reference}/hali/").json()["status"], "pending")
        q = {"OrderTrackingId": "trk-1", "OrderMerchantReference": txn.reference}
        self.assertContains(self.client.get("/lipia/matokeo/", q), "Tunasubiri")
        self.fake.status_code = 1
        self.assertEqual(self.client.get(f"/lipia/{txn.reference}/hali/").json()["status"], "success")
        r = self.client.get("/lipia/matokeo/", q)
        self.assertContains(r, "Asante sana")
        self.assertContains(r, self.plan.name)
        self.assertNotIn(r.headers.get("X-Frame-Options", "SAMEORIGIN"), ("DENY",))
        self.assertContains(self.client.get("/lipia/matokeo/", {**q, "OrderTrackingId": "guess"}), "Hatukupata")

    def test_failed_payment_shows_retry(self):
        _, txn = self.start()
        self.fake.status_code = 2
        r = self.client.get("/lipia/matokeo/", {"OrderTrackingId": "trk-1", "OrderMerchantReference": txn.reference})
        self.assertContains(r, "Malipo hayakukamilika")
        self.assertFalse(Subscription.objects.exists())

    def test_others_cannot_see_my_checkout(self):
        _, txn = self.start()
        self.client.get("/lipia/toka/")
        f.user(email="mwingine@example.com")
        self.client.post("/lipia/", {"action": "login", "identifier": "mwingine@example.com", "password": "Imani-Thabiti-2026"})
        self.assertEqual(self.client.get(f"/lipia/{txn.reference}/").status_code, 404)
        self.assertEqual(self.client.get(f"/lipia/{txn.reference}/hali/").status_code, 404)

    def test_gateway_down_does_not_break_pages(self):
        _, txn = self.start()
        with mock.patch("apps.payments.gateways.requests.request", side_effect=ConnectionError("down")):
            cache.clear()
            self.sign_in()
            self.assertEqual(self.client.get(f"/lipia/{txn.reference}/hali/").json()["status"], "pending")
            r = self.client.get("/lipia/ipn/", {"OrderTrackingId": "trk-1", "OrderMerchantReference": txn.reference})
            self.assertEqual(r.json()["status"], 500)
