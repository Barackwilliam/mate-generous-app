from django.core.files.base import ContentFile
from django.test import TestCase

from apps.catalog.models import AboutPage, Content, Series
from apps.catalog.restore import restore
from apps.catalog.storage import private_storage


class RestoreTests(TestCase):
    def test_audio_series_and_about_text_come_back_and_link_saved_files(self):
        name = private_storage().save("audio/zaburi-91.mp3", ContentFile(b"mp3"))
        self.addCleanup(private_storage().delete, name)
        AboutPage.objects.filter(pk=1).update(story_en="Our own story")

        restore(log=lambda *_: None)

        self.assertTrue(Series.objects.filter(slug="biblia-kwa-sauti").exists())
        self.assertEqual(Content.objects.filter(series__slug="biblia-kwa-sauti").count(), 6)
        self.assertTrue(Content.objects.filter(slug="filamu-ya-yesu-kwa-sauti").exists())
        z = Content.objects.get(slug="biblia-kwa-sauti-zaburi-91")
        self.assertEqual(z.audio_file.name, "audio/zaburi-91.mp3")
        self.assertEqual(z.audio_duration_seconds, 116)
        self.assertFalse(Content.objects.get(slug="biblia-kwa-sauti-ezekieli-3").audio_file)

        about = AboutPage.objects.get(pk=1)
        self.assertTrue(about.story.startswith("Kesha la Usiku lilianza"))
        self.assertEqual(about.story_en, "Our own story", "text the client wrote is kept")
        self.assertEqual(about.services.count(), 4)

        restore(log=lambda *_: None)  # running again changes nothing
        self.assertEqual(about.services.count(), 4)
        self.assertEqual(Content.objects.filter(series__slug="biblia-kwa-sauti").count(), 6)
