import shutil
import tempfile

from django.core.files.uploadedfile import SimpleUploadedFile
from django.test import TestCase, override_settings
from django.urls import reverse

from apps.accounts.models import User
from apps.catalog.admin_audio import ContentAdminForm

from . import factories

MEDIA = tempfile.mkdtemp()


@override_settings(MEDIA_ROOT=MEDIA, AUDIO_MAX_MB=1)
class AdminAudioTests(TestCase):
    @classmethod
    def tearDownClass(cls):
        super().tearDownClass()
        shutil.rmtree(MEDIA, ignore_errors=True)

    def form(self, audio, **extra):
        item = factories.content()
        data = {f: getattr(item, f) for f in ("title", "slug", "kind", "access_level", "status", "body", "prayer")}
        data.update(category=item.category_id, publish_at=item.publish_at.strftime("%Y-%m-%d %H:%M:%S"),
                    price="0", order_in_series="0", **extra)
        return ContentAdminForm(data, {"audio_file": audio} if audio else {}, instance=item)

    def test_wrong_type_and_too_big_are_refused(self):
        bad = self.form(SimpleUploadedFile("ujumbe.exe", b"x", content_type="application/octet-stream"))
        self.assertFalse(bad.is_valid())
        self.assertIn("audio_file", bad.errors)
        big = self.form(SimpleUploadedFile("ujumbe.mp3", b"x" * (1024 * 1024 + 1), content_type="audio/mpeg"))
        self.assertFalse(big.is_valid())
        self.assertIn("kubwa", str(big.errors["audio_file"]))

    def test_file_and_link_together_are_refused(self):
        f = self.form(SimpleUploadedFile("a.mp3", b"ID3", content_type="audio/mpeg"), audio_url="https://example.com/a.mp3")
        self.assertFalse(f.is_valid())
        self.assertIn("audio_url", f.errors)

    def test_good_mp3_saves_and_admin_shows_player(self):
        f = self.form(SimpleUploadedFile("Kesha 1.mp3", b"ID3", content_type="audio/mpeg"), audio_duration_seconds="420")
        self.assertTrue(f.is_valid(), f.errors)
        item = f.save()
        self.assertTrue(item.has_audio)
        admin = User.objects.create_superuser("admin@example.com", "x", full_name="A")
        self.client.force_login(admin)
        page = self.client.get(f"/admin/catalog/content/{item.pk}/change/").content.decode()
        self.assertIn('accept="audio/*', page)
        self.assertIn("Audio iliyopo sasa", page)
        self.assertIn("Supabase Storage haijawekwa", page)  # tests run without the bucket
        listing = self.client.get("/admin/catalog/content/?audio=yes").content.decode()
        self.assertIn(item.title, listing)
        self.assertNotIn(item.title, self.client.get("/admin/catalog/content/?audio=no").content.decode())


@override_settings(MEDIA_ROOT=MEDIA, AUDIO_MAX_MB=1)
class DashboardAndUploadPageTests(TestCase):
    def setUp(self):
        self.admin = User.objects.create_superuser("admin@example.com", "x", full_name="Neema Joseph")
        self.client.force_login(self.admin)
        self.item = factories.content(title="Nuru Gizani")

    def test_dashboard_has_quick_actions_and_todo(self):
        page = self.client.get("/admin/").content.decode()
        for text in ("KESHA LA USIKU", "Neema", "Andika ujumbe mpya", "Pakia audio", "Jumbe zangu", "Hariri Kuhusu Sisi",
                     "Jinsi ya kuweka ujumbe", "Zinasubiri audio", "Nuru Gizani"):
            self.assertIn(text, page)

    def test_login_lands_on_dashboard(self):
        self.client.logout()
        r = self.client.post("/admin/login/", {"username": "admin@example.com", "password": "x"})
        self.assertEqual(r.status_code, 302)
        self.assertEqual(r["Location"], "/admin/")

    def test_upload_page_preselects_and_saves_over_ajax(self):
        url = "/admin/catalog/content/upload-audio/"
        page = self.client.get(f"{url}?content={self.item.pk}").content.decode()
        self.assertIn("Chagua ujumbe", page)
        self.assertIn(f'value="{self.item.pk}" checked', page)
        ajax = {"HTTP_X_REQUESTED_WITH": "XMLHttpRequest"}
        r = self.client.post(url, {"content": self.item.pk}, **ajax)
        self.assertEqual(r.status_code, 400)
        self.assertIn("hatua 2", r.json()["error"])
        bad = SimpleUploadedFile("a.exe", b"x", content_type="application/octet-stream")
        self.assertEqual(self.client.post(url, {"content": self.item.pk, "audio_file": bad}, **ajax).status_code, 400)
        good = SimpleUploadedFile("kesha.mp3", b"ID3", content_type="audio/mpeg")
        r = self.client.post(url, {"content": self.item.pk, "audio_file": good, "duration": "421"}, **ajax)
        self.assertTrue(r.json()["ok"], r.content)
        self.item.refresh_from_db()
        self.assertTrue(self.item.audio_file.name.startswith("audio/kesha"))
        self.assertEqual(self.item.audio_duration_seconds, 421)
        # The row action goes straight to the page with this message chosen.
        r = self.client.get(reverse("admin:catalog_content_row_upload_audio", args=[self.item.pk]))
        self.assertEqual(r.status_code, 302)
        self.assertIn(f"?content={self.item.pk}", r["Location"])


@override_settings(MEDIA_ROOT=MEDIA)
class SimpleContentFormTests(TestCase):
    """The one-page form: two buttons publish or keep a draft, and the technical fields fill themselves."""

    def setUp(self):
        self.client.force_login(User.objects.create_superuser("admin@example.com", "x", full_name="A"))
        self.cat = factories.category()

    def post(self, button, **extra):
        data = {"title": "Mungu Hajakuacha", "category": self.cat.pk, "scripture_reference": "Zaburi 30:5",
                "scripture_text": "Kilio huja usiku, furaha asubuhi.", "body": "<p>Usiku si mwisho wa hadithi yako.</p>",
                "access_level": "free", "publish_at_0": "2026-01-01", "publish_at_1": "08:00:00",
                "kind": "devotional", "order_in_series": "0", button: "1", **extra}
        return self.client.post(reverse("admin:catalog_content_add"), data)

    def test_page_shows_only_the_simple_fields_and_two_buttons(self):
        page = self.client.get(reverse("admin:catalog_content_add")).content.decode()
        for text in ("Kichwa cha ujumbe", "Mfululizo (si lazima)", "Nani anasoma?", "Wote (bure)", "Wanachama tu",
                     "Mipangilio ya ziada", 'name="_publish"', 'name="_draft"', "Hifadhi rasimu", "Chapisha"):
            self.assertIn(text, page)
        self.assertNotIn('name="_addanother"', page)

    def test_chapisha_publishes_and_fills_summary_and_share_text(self):
        r = self.post("_publish")
        self.assertRedirects(r, reverse("admin:catalog_content_changelist"))
        item = factories.Content.objects.get(title="Mungu Hajakuacha")
        self.assertEqual(item.status, "published")
        self.assertEqual(item.summary, "Usiku si mwisho wa hadithi yako.")
        self.assertEqual(item.share_excerpt, "Kilio huja usiku, furaha asubuhi.")
        self.assertTrue(item.slug)

    def test_hifadhi_rasimu_keeps_it_out_of_the_app(self):
        self.post("_draft")
        self.assertEqual(factories.Content.objects.get(title="Mungu Hajakuacha").status, "draft")

    def test_a_refused_audio_upload_shows_a_message_instead_of_a_server_error(self):
        from unittest import mock
        audio = SimpleUploadedFile("kitabu.mp3", b"ID3", content_type="audio/mpeg")
        with mock.patch("django.db.models.fields.files.FieldFile.save", side_effect=OSError("EntityTooLarge")):
            r = self.post("_publish", audio_file=audio)
        self.assertEqual(r.status_code, 302)
        self.assertFalse(factories.Content.objects.filter(title="Mungu Hajakuacha").exists())
        page = self.client.get(r["Location"]).content.decode()
        self.assertIn("Audio haikupakiwa", page)
