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

    def test_demo_content_is_removed_but_the_clients_own_stays(self):
        from importlib import import_module

        from django.apps import apps

        from apps.catalog.models import AboutPage, Category

        clean = import_module("apps.catalog.migrations.0009_remove_demo_content").clean
        call_command("seed_sample_content", stdout=StringIO())
        kesha = Category.objects.get(slug="kesha-la-usiku")
        Content.objects.create(slug="mungu-hajasahau-maombi-yako", title="AI", category=kesha, body="<p>x</p>")
        Content.objects.create(slug="ujumbe-wa-mteja", title="Ujumbe wa mteja", category=kesha, body="<p>y</p>")
        about = AboutPage.load()
        about.vision = "Maono halisi ya huduma"
        about.save()

        clean(apps, None)

        self.assertEqual(list(Content.objects.values_list("slug", flat=True)), ["ujumbe-wa-mteja"])
        about.refresh_from_db()
        self.assertEqual(about.story, "")  # untouched sample text is cleared
        self.assertEqual(about.vision, "Maono halisi ya huduma")  # the client's edit stays
        self.assertEqual(about.name, "Pastor Makore")
        self.assertFalse(about.services.exists())
        self.assertEqual(self.client.get("/api/home/").status_code, 200)

    def test_topics_endpoint_lists_used_topics(self):
        call_command("seed_sample_content", stdout=StringIO())
        names = [t["name"] for t in self.client.get("/api/topics/").json()]
        self.assertIn("Tumaini", names)
        self.assertNotIn("", names)
