from io import StringIO

from django.core.management import call_command
from rest_framework.test import APITestCase

from apps.catalog.models import Category, Content


class SeedTests(APITestCase):
    def test_seed_fills_the_app_and_is_safe_to_rerun(self):
        call_command("seed_sample_content", stdout=StringIO())
        count = Content.objects.count()
        self.assertGreaterEqual(count, 15)
        call_command("seed_sample_content", stdout=StringIO())
        self.assertEqual(Content.objects.count(), count)

        kesha = Category.objects.get(slug="kesha-la-usiku")
        self.assertEqual((kesha.icon, kesha.accent_color), ("cross", "#F5B544"))
        self.assertEqual(Category.objects.get(slug="unabii").name_en, "Prophecy")

        home = self.client.get("/api/home/").json()
        self.assertEqual(home["tonight"]["title"], "Kilio Hudumu Usiku Mmoja")
        self.assertTrue(any(s["items"] for s in home["sections"] if "items" in s))

    def test_once_is_for_an_empty_install_and_never_brings_samples_back(self):
        from . import factories as f

        call_command("seed_sample_content", "--once", stdout=StringIO())
        self.assertTrue(Content.objects.filter(slug="nuru-gizani").exists())
        Content.objects.filter(slug="nuru-gizani").delete()
        call_command("seed_sample_content", "--once", stdout=StringIO())
        self.assertFalse(Content.objects.filter(slug="nuru-gizani").exists())

        # "Futa sampuli" also removes the sample author; real content keeps them away.
        from apps.catalog.importer import remove_samples
        remove_samples()
        f.content("Ujumbe wa admin")
        call_command("seed_sample_content", "--once", stdout=StringIO())
        self.assertEqual(list(Content.objects.values_list("title", flat=True)), ["Ujumbe wa admin"])

    def test_deploy_loads_the_kesha_messages_on_a_new_database_only(self):
        from pathlib import Path

        from django.conf import settings

        path = str(Path(settings.BASE_DIR) / "content" / "kesha-1.json")
        call_command("import_content", "--if-empty", path, stdout=StringIO())
        self.assertEqual(Content.objects.filter(category__slug="kesha-la-usiku").count(), 8)
        home = self.client.get("/api/home/").json()
        self.assertEqual(home["tonight"]["category"]["slug"], "kesha-la-usiku")

        first = Content.objects.order_by("id").first()
        first.title = "Kichwa kilichohaririwa na admin"
        first.save()
        out = StringIO()
        call_command("import_content", "--if-empty", path, stdout=out)
        self.assertIn("skipped", out.getvalue())
        first.refresh_from_db()
        self.assertEqual(first.title, "Kichwa kilichohaririwa na admin")

    def test_topics_endpoint_lists_used_topics(self):
        call_command("seed_sample_content", stdout=StringIO())
        names = [t["name"] for t in self.client.get("/api/topics/").json()]
        self.assertIn("Tumaini", names)
        self.assertNotIn("", names)
