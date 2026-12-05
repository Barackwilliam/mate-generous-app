from django.core.cache import cache
from django.test import TestCase
from rest_framework.test import APIClient

from apps.accounts.models import User
from apps.audit.models import AuditLog
from apps.catalog.tests import factories
from apps.library.models import ReadingDay, SavedItem
from apps.payments.models import Transaction

PASSWORD = "Imani-Thabiti-2026"


class DeleteAccountTests(TestCase):
    def setUp(self):
        cache.clear()  # auth throttling is shared between tests
        self.user = factories.user(phone="0712345678")
        SavedItem.objects.create(user=self.user, content=factories.content(), kind="bookmark")
        ReadingDay.objects.create(user=self.user, date="2026-12-01")
        self.tx = Transaction.objects.create(user=self.user, kind="subscription", plan=factories.plan(),
                                             amount=5000, phone="255712345678", network="mpesa")
        self.api = APIClient()
        self.api.force_authenticate(self.user)

    def assert_deleted(self, via):
        u = User.objects.get(pk=self.user.pk)
        self.assertFalse(u.is_active)
        self.assertFalse(u.has_usable_password())
        self.assertIsNone(u.phone)
        self.assertTrue(u.email.endswith("@deleted.invalid"))
        self.assertEqual(u.full_name, "Akaunti iliyofutwa")
        self.assertFalse(SavedItem.objects.filter(user=u).exists())
        self.assertFalse(ReadingDay.objects.filter(user=u).exists())
        self.tx.refresh_from_db()
        self.assertEqual(self.tx.phone, "******678")  # payment record kept, number hidden
        log = AuditLog.objects.get(action=AuditLog.Action.USER_DELETE)
        self.assertEqual(log.details["via"], via)
        # The same email can register again afterwards.
        self.assertEqual(APIClient().post("/api/auth/register/", {"email": "msomaji@example.com", "full_name": "M",
                                                                   "password": PASSWORD}).status_code, 201)

    def test_wrong_password_keeps_the_account(self):
        r = self.api.post("/api/auth/me/delete/", {"password": "kosa"})
        self.assertEqual(r.status_code, 400)
        self.assertTrue(User.objects.get(pk=self.user.pk).is_active)

    def test_app_deletion_scrubs_personal_data(self):
        self.assertEqual(self.api.post("/api/auth/me/delete/", {"password": PASSWORD}).status_code, 204)
        self.assert_deleted("app")
        r = APIClient().post("/api/auth/login/", {"identifier": "0712345678", "password": PASSWORD})
        self.assertEqual(r.status_code, 400)

    def test_staff_cannot_delete_themselves_from_the_app(self):
        admin = User.objects.create_superuser("admin@example.com", PASSWORD, full_name="A")
        self.api.force_authenticate(admin)
        self.assertEqual(self.api.post("/api/auth/me/delete/", {"password": PASSWORD}).status_code, 403)

    def test_web_page(self):
        page = self.client.get("/account/delete/")
        self.assertContains(page, "Futa akaunti yangu")
        r = self.client.post("/account/delete/", {"identifier": "0712345678", "password": PASSWORD})
        self.assertContains(r, "thibitisha")  # the confirm box is required
        r = self.client.post("/account/delete/", {"identifier": "0712345678", "password": "kosa", "confirm": "1"})
        self.assertContains(r, "si sahihi")
        r = self.client.post("/account/delete/", {"identifier": "0712345678", "password": PASSWORD, "confirm": "1"})
        self.assertContains(r, "Akaunti imefutwa")
        self.assert_deleted("web")
