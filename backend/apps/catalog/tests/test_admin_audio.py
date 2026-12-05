import shutil
import tempfile

from django.core.files.uploadedfile import SimpleUploadedFile
from django.test import TestCase, override_settings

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
