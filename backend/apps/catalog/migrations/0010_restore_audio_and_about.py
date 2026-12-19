"""Bring back the trial audio series (Biblia kwa Sauti, Filamu ya Yesu) and the
Kuhusu Sisi text that 0009 removed: the user asked for them again (Dec 2026).

It runs the current importer once on the live database. The test database
skips it so tests start empty; apps/catalog/tests/test_restore.py covers it.
"""

import sys

from django.db import migrations


def restore(apps, schema_editor):
    if "test" in sys.argv:
        return
    from apps.catalog.restore import restore as run
    run()


class Migration(migrations.Migration):
    dependencies = [("catalog", "0009_remove_demo_content")]
    operations = [migrations.RunPython(restore, migrations.RunPython.noop)]
