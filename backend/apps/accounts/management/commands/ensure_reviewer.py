"""Keep a Google Play reviewer account ready, with Premium access.

Runs on every deploy (render.yaml). It does nothing unless REVIEWER_EMAIL and
REVIEWER_PASSWORD are set on the server, so the password never lives in git.
Give the same email and password to Google in Play Console → App access.
"""

from datetime import timedelta

from django.conf import settings
from django.core.management.base import BaseCommand
from django.utils import timezone

from apps.accounts.models import User
from apps.audit.models import AuditLog, record
from apps.subscriptions.models import Plan, Subscription

NOTE = "Akaunti ya mkaguzi wa Google Play"


class Command(BaseCommand):
    help = "Create or refresh the Google Play reviewer account (REVIEWER_EMAIL / REVIEWER_PASSWORD)."

    def handle(self, *args, **options):
        email, password = settings.REVIEWER_EMAIL.strip().lower(), settings.REVIEWER_PASSWORD
        if not (email and password):
            self.stdout.write("Reviewer account: REVIEWER_EMAIL/REVIEWER_PASSWORD not set, skipped.")
            return
        user = User.objects.filter(email=email).first()
        if user is None:
            user = User.objects.create_user(email=email, password=password, full_name="Google Play Reviewer")
        elif user.is_staff:
            self.stderr.write("Reviewer account: that email belongs to a staff member, refused.")
            return
        else:
            user.set_password(password)
            user.is_active = True
            user.save(update_fields=["password", "is_active"])

        plan, _ = Plan.objects.get_or_create(
            code="mkaguzi", defaults={"name": "Mkaguzi (Google Play)", "tier": Plan.Tier.PREMIUM,
                                      "duration_days": 365, "price": 0, "is_active": False, "order": 999})
        now = timezone.now()
        if not Subscription.objects.filter(user=user, status=Subscription.Status.ACTIVE,
                                           tier=Plan.Tier.PREMIUM, expires_at__gt=now + timedelta(days=60)).exists():
            sub = Subscription.objects.create(user=user, plan=plan, starts_at=now, expires_at=now + timedelta(days=365),
                                              source=Subscription.Source.MANUAL, note=NOTE)
            record(AuditLog.Action.SUBSCRIPTION_MANUAL_GRANT, actor=None, target_user=user, obj=sub, reason=NOTE)
        self.stdout.write(f"Reviewer account ready: {email} (Premium).")
