"""Removes the demonstration content written with AI, so the client starts from a clean app.

Only the known demo items are removed (by slug): anything the client added in the
dashboard stays. Departments, plans and Home sections stay. The sample "Kuhusu Sisi"
text is cleared only where it was not edited.
"""

from django.db import migrations

CONTENT = [
    # backend/content/kesha-1.json
    "machozi-ya-usiku-furaha-ya-asubuhi", "lala-kwa-amani-mungu-anakulinda", "usikate-tamaa-wakati-mungu-anachelewa",
    "mungu-hajasahau-maombi-yako", "ahadi-za-mungu-hazina-tarehe-ya-kuisha", "usiku-wa-leo-sio-mwisho-wa-maisha",
    "amani-ya-mungu-katikati-ya-mawazo", "yesu-anakupa-amani-isiyoegemea-mazingira",
    # Biblia kwa Sauti and Filamu ya Yesu (test audio)
    "biblia-kwa-sauti-zaburi-91", "biblia-kwa-sauti-wafilipi-4", "biblia-kwa-sauti-wakolosai-4",
    "biblia-kwa-sauti-ezekieli-3", "biblia-kwa-sauti-ufunuo-17", "biblia-kwa-sauti-mathayo-5-9",
    "filamu-ya-yesu-kwa-sauti",
    # seed_sample_content
    "kilio-hudumu-usiku-mmoja", "mungu-wa-saa-nne", "nuru-gizani", "usiogope-ni-mimi", "mlinzi-asiyesinzia",
    "rehema-mpya-kila-asubuhi", "asubuhi-bila-kinyongo", "ulipokataliwa", "ndoto-zilizovunjika",
    "kusamehe-kusiko-na-masharti", "mawasiliano-ya-moyo", "migogoro-yenye-afya", "danieli-2-sanamu-na-jiwe",
    "danieli-1-msimamo", "jumbe-za-malaika-watatu", "msamaha-unaoponya",
]
SERIES = [
    "mungu-anapoingia-usiku", "katika-msimu-wa-kusubiri", "ahadi-zake-hazishindwi", "biblia-kwa-sauti",
    "vitabu-vya-sauti", "zaburi-za-usiku", "kuanza-upya", "ndoa-imara", "danieli",
]
AUTHORS = ["mch-mate-generous", "mate-sample", "rehema-sample"]

# The sample "Kuhusu Sisi" text from migration 0008 (name and Zaburi 119:105 stay).
ABOUT_SAMPLE = dict(
    role="Mwanzilishi wa Kesha la Usiku",
    role_en="Founder of Kesha la Usiku",
    story=("Kesha la Usiku lilianza kama kikundi kidogo cha maombi ya usiku, ambapo waumini walikutana kusoma "
           "Neno la Mungu na kuombeana kabla ya kulala. Leo, kupitia app hii, ibada hiyo inawafikia watu wengi "
           "popote walipo, kila usiku."),
    story_en=("Kesha la Usiku began as a small night prayer group, where believers met to read God's Word and pray "
              "for one another before sleep. Today, through this app, that devotional reaches many people wherever "
              "they are, every night."),
    vision="Kuona kila familia ikimaliza siku yake ikiwa na Neno la Mungu moyoni, tumaini jipya, na amani ya Kristo.",
    vision_en="To see every family end the day with God's Word in their heart, new hope, and the peace of Christ.",
    location="Dar es Salaam, Tanzania",
    location_en="Dar es Salaam, Tanzania",
)
SERVICE_SAMPLE = {"Ibada ya kila usiku", "Mahubiri na mafundisho", "Ndoa na familia", "Maombi na ushauri"}


def clean(apps, schema_editor):
    Content = apps.get_model("catalog", "Content")
    Series = apps.get_model("catalog", "Series")
    Author = apps.get_model("catalog", "Author")
    Topic = apps.get_model("catalog", "Topic")
    AboutPage = apps.get_model("catalog", "AboutPage")
    AboutService = apps.get_model("catalog", "AboutService")

    Content.objects.filter(slug__in=CONTENT).delete()
    Series.objects.filter(slug__in=SERIES, contents__isnull=True).delete()
    Author.objects.filter(slug__in=AUTHORS, contents__isnull=True).delete()
    Topic.objects.filter(contents__isnull=True).delete()

    about = AboutPage.objects.filter(pk=1).first()
    if about:
        changed = [f for f, v in ABOUT_SAMPLE.items() if getattr(about, f) == v]
        for f in changed:
            setattr(about, f, "")
        if changed:
            about.save(update_fields=changed)
        services = list(AboutService.objects.filter(about=about))
        if services and {s.title for s in services} == SERVICE_SAMPLE:
            AboutService.objects.filter(about=about).delete()


class Migration(migrations.Migration):
    dependencies = [("catalog", "0008_seed_about_page")]
    operations = [migrations.RunPython(clean, migrations.RunPython.noop)]
