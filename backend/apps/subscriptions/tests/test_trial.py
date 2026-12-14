from datetime import timedelta

from django.utils import timezone
from rest_framework.test import APITestCase

from apps.catalog.models import Category, Content
from apps.subscriptions.models import Plan, Subscription, create_subscription, start_trial


class FreeTrialTests(APITestCase):
    def register(self, email="neema@example.com"):
        r = self.client.post("/api/auth/register/", {"email": email, "full_name": "Neema",
                                                     "password": "Imani-Thabiti-2026"}, format="json")
        self.assertEqual(r.status_code, 201, r.content)
        self.client.credentials(HTTP_AUTHORIZATION=f"Bearer {r.json()['tokens']['access']}")
        return r

    def test_a_new_account_reads_premium_free_for_30_days(self):
        kesha = Category.objects.get(slug="kesha-la-usiku")
        Content.objects.create(slug="siri", title="Siri", category=kesha, body="<p>Ndani</p>",
                               access_level="premium", status="published")
        self.register()
        me = self.client.get("/api/subscriptions/me/").json()
        self.assertEqual(me["tier"], "premium")
        self.assertTrue(me["is_trial"])
        days = (timezone.datetime.fromisoformat(me["expires_at"].replace("Z", "+00:00")) - timezone.now()).days
        self.assertIn(days, (29, 30))
        self.assertFalse(self.client.get("/api/contents/siri/").json()["is_locked"])

        # Paying during the trial: no longer "only the trial".
        sub = Subscription.objects.get()
        create_subscription(sub.user, Plan.objects.get(code="monthly"), source=Subscription.Source.MANUAL, note="t")
        self.assertFalse(self.client.get("/api/subscriptions/me/").json()["is_trial"])

    def test_after_the_trial_premium_is_locked(self):
        self.register()
        sub = Subscription.objects.get()
        sub.expires_at = timezone.now() - timedelta(minutes=1)
        sub.save()
        me = self.client.get("/api/subscriptions/me/").json()
        self.assertIsNone(me["tier"])
        self.assertFalse(me["is_trial"])

    def test_one_trial_per_account_and_the_admin_can_switch_it_off(self):
        self.register()
        user = Subscription.objects.get().user
        self.assertIsNone(start_trial(user))
        self.assertEqual(Subscription.objects.count(), 1)

        Plan.objects.filter(code="free-trial").update(duration_days=0)
        self.client.credentials()
        self.register(email="juma@example.com")
        self.assertEqual(Subscription.objects.count(), 1)

    def test_the_trial_plan_is_never_for_sale(self):
        codes = [p["code"] for p in self.client.get("/api/subscriptions/plans/").json()]
        self.assertNotIn("free-trial", codes)
