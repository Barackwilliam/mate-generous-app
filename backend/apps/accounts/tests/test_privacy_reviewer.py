from django.core.management import call_command
from django.test import TestCase, override_settings

from apps.accounts.models import User
from apps.subscriptions.models import Subscription


@override_settings(LEGAL_CONTACT_EMAIL="msaada@example.com", LEGAL_OWNER_NAME="Huduma ya Kesha", PUBLIC_BASE_URL="https://kesha.example")
class PrivacyTests(TestCase):
    def test_web_page_in_both_languages(self):
        r = self.client.get("/faragha/")
        self.assertContains(r, "Sera ya Faragha")
        self.assertContains(r, "msaada@example.com")
        self.assertContains(r, "https://kesha.example/account/delete/")
        self.assertContains(self.client.get("/faragha/?lang=en"), "Privacy policy")
        self.assertEqual(self.client.get("/privacy/").status_code, 200)

    def test_api_for_the_app(self):
        data = self.client.get("/api/auth/privacy/?lang=en").json()
        self.assertEqual(data["lang"], "en")
        self.assertIn("Pesapal", data["html"])
        self.assertEqual(data["url"], "https://kesha.example/faragha/")
        self.assertIn("Huduma ya Kesha", self.client.get("/api/auth/privacy/").json()["html"])


class ReviewerTests(TestCase):
    def test_skipped_without_settings(self):
        call_command("ensure_reviewer")
        self.assertFalse(User.objects.exists())

    @override_settings(REVIEWER_EMAIL="Reviewer@Example.com", REVIEWER_PASSWORD="Kesha-Review-2026")
    def test_creates_premium_reviewer_once(self):
        call_command("ensure_reviewer")
        call_command("ensure_reviewer")
        user = User.objects.get(email="reviewer@example.com")
        self.assertTrue(user.check_password("Kesha-Review-2026"))
        subs = Subscription.objects.filter(user=user)
        self.assertEqual(subs.count(), 1)
        self.assertEqual(subs.first().tier, "premium")
        r = self.client.post("/api/auth/login/", {"identifier": "reviewer@example.com", "password": "Kesha-Review-2026"},
                             content_type="application/json")
        self.assertEqual(r.status_code, 200)
        me = self.client.get("/api/subscriptions/me/", HTTP_AUTHORIZATION=f"Bearer {r.json()['tokens']['access']}").json()
        self.assertEqual(me["tier"], "premium")

    @override_settings(REVIEWER_EMAIL="admin@example.com", REVIEWER_PASSWORD="x-long-password-1")
    def test_never_touches_staff(self):
        User.objects.create_user(email="admin@example.com", password="Old-pass-123", full_name="A", is_staff=True)
        call_command("ensure_reviewer")
        self.assertTrue(User.objects.get(email="admin@example.com").check_password("Old-pass-123"))
