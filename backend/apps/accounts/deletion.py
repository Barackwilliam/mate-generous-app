"""Deleting an account at the user's request (Google Play requires this).

Personal data goes: name, email, phone, password, reading history, saved
items and streak. Payment records cannot be deleted because tax and audit
rules require them, so the transactions (with the phone number masked) stay attached to an anonymous,
switched-off account that can never sign in again. An audit entry records
that the deletion happened.
"""

from django.db import transaction

from apps.audit.models import AuditLog, record

DELETED_NAME = "Akaunti iliyofutwa"


class CannotDelete(Exception):
    pass


@transaction.atomic
def delete_account(user, *, via):
    if user.is_staff or user.is_superuser:
        raise CannotDelete("Akaunti za wasimamizi hufutwa na msimamizi mkuu kwenye dashboard.")
    user.saved_items.all().delete()
    user.progress.all().delete()
    user.reading_days.all().delete()
    user.reset_codes.all().delete()
    for tx in user.transactions.all():  # keep the record, hide the number
        tx.phone = "*" * 6 + tx.phone[-3:]
        tx.save(update_fields=["phone"])
    user.email = f"deleted-{user.pk}@deleted.invalid"
    user.phone = None
    user.full_name = DELETED_NAME
    user.is_active = False
    user.set_unusable_password()
    user.save()
    record(AuditLog.Action.USER_DELETE, target_user=user, obj=user, reason="Ombi la mtumiaji", via=via)
