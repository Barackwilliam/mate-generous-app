from django.db import migrations, models


def add_trial_plan(apps, schema_editor):
    # Premium for 30 days, free, and never for sale (inactive): given on sign-up.
    Plan = apps.get_model("subscriptions", "Plan")
    Plan.objects.get_or_create(
        code="free-trial",
        defaults={"name": "Mwezi wa bure", "tier": "premium", "duration_days": 30, "price": 0,
                  "is_active": False, "order": 999,
                  "description": "Kila akaunti mpya inapata premium bure kwa siku hizi. Weka 0 kuzima."},
    )


class Migration(migrations.Migration):
    dependencies = [("subscriptions", "0003_swahili_admin_names")]
    operations = [
        migrations.AlterField(
            model_name="subscription",
            name="source",
            field=models.CharField(
                choices=[("payment", "Payment"), ("manual", "Manual (admin)"), ("trial", "Free trial")],
                default="payment", max_length=10),
        ),
        migrations.RunPython(add_trial_plan, migrations.RunPython.noop),
    ]
