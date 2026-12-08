import io
import shutil
import tempfile

from PIL import Image
from django.core.files.uploadedfile import SimpleUploadedFile
from django.test import TestCase, override_settings

from apps.accounts.models import User
from apps.catalog.models import AboutPage, AboutService

def png():
    buf = io.BytesIO()
    Image.new("RGB", (8, 8), "navy").save(buf, "PNG")
    return buf.getvalue()


class AboutApiTests(TestCase):
    def test_sample_page_exists_in_both_languages(self):
        sw = self.client.get("/api/about/").json()
        self.assertEqual(sw["name"], "Pastor Makore")
        self.assertEqual(sw["role"], "Mwanzilishi wa Kesha la Usiku")
        self.assertEqual(sw["verse_ref"], "Zaburi 119:105")
        self.assertEqual([s["title"] for s in sw["services"]][0], "Ibada ya kila usiku")
        self.assertIsNone(sw["photo"])  # the app falls back to its own picture
        self.assertIsNone(sw["email"])  # empty contacts are hidden
        en = self.client.get("/api/about/", {"lang": "en"}).json()
        self.assertEqual(en["role"], "Founder of Kesha la Usiku")
        self.assertEqual(en["services"][0]["title"], "Nightly devotional")

    def test_english_falls_back_to_swahili(self):
        about = AboutPage.load()
        about.story, about.story_en = "Hadithi mpya", ""
        about.save()
        AboutService.objects.create(about=about, title="Huduma mpya", order=99)
        en = self.client.get("/api/about/", {"lang": "en"}).json()
        self.assertEqual(en["story"], "Hadithi mpya")
        self.assertEqual(en["services"][-1]["title"], "Huduma mpya")

    def test_there_is_only_ever_one_page(self):
        AboutPage(name="Mwingine").save()
        self.assertEqual(AboutPage.objects.count(), 1)
        self.assertEqual(AboutPage.load().name, "Mwingine")


class AboutAdminTests(TestCase):
    def setUp(self):
        self.media = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, self.media, ignore_errors=True)
        admin = User.objects.create_superuser(email="admin@example.com", password="Siri-Ndefu-2026", full_name="Admin")
        self.client.force_login(admin)

    def test_sidebar_link_opens_the_page_and_saving_updates_the_app(self):
        r = self.client.get("/admin/catalog/aboutpage/")
        self.assertRedirects(r, "/admin/catalog/aboutpage/1/change/")
        page = self.client.get("/admin/catalog/aboutpage/1/change/")
        self.assertContains(page, "Mawasiliano")
        self.assertContains(page, "Tunachofanya")
        about = AboutPage.load()
        services = list(about.services.all())
        data = {
            "name": "Mch. Makore", "role": "Mchungaji mkuu", "role_en": "Senior pastor",
            "verse_text": "Bwana ndiye mchungaji wangu", "verse_ref": "Zaburi 23:1", "verse_text_en": "", "verse_ref_en": "",
            "story": "Hadithi", "story_en": "", "vision": "Maono", "vision_en": "",
            "email": "info@kesha.example", "phone": "+255 712 000 111", "whatsapp": "+255712000111",
            "location": "Mwanza", "location_en": "",
            "services-TOTAL_FORMS": str(len(services) + 1), "services-INITIAL_FORMS": str(len(services)),
            "services-MIN_NUM_FORMS": "0", "services-MAX_NUM_FORMS": "1000",
        }
        for i, s in enumerate(services):
            data.update({f"services-{i}-id": s.pk, f"services-{i}-about": about.pk, f"services-{i}-icon": s.icon,
                         f"services-{i}-title": s.title, f"services-{i}-title_en": s.title_en, f"services-{i}-order": s.order})
        n = len(services)
        data.update({f"services-{n}-about": about.pk, f"services-{n}-icon": "church", f"services-{n}-title": "Kanisa la nyumbani",
                     f"services-{n}-title_en": "", f"services-{n}-order": "9"})
        data["photo"] = SimpleUploadedFile("mchungaji.png", png(), content_type="image/png")
        with override_settings(MEDIA_ROOT=self.media):
            r = self.client.post("/admin/catalog/aboutpage/1/change/", data, follow=True)
            self.assertContains(r, "Kuhusu Sisi imehifadhiwa")
            api = self.client.get("/api/about/").json()
        self.assertEqual(api["name"], "Mch. Makore")
        self.assertEqual(api["email"], "info@kesha.example")
        self.assertEqual(api["services"][-1], {"icon": "church", "title": "Kanisa la nyumbani"})
        self.assertIn("about/mchungaji", api["photo"])

    def test_cannot_add_or_delete(self):
        self.assertEqual(self.client.get("/admin/catalog/aboutpage/add/").status_code, 403)
        self.assertEqual(self.client.get("/admin/catalog/aboutpage/1/delete/").status_code, 403)
