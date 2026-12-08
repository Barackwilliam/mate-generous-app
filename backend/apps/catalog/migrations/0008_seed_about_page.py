"""Sample "Kuhusu Sisi" text, so the page is never empty. The client replaces it in the dashboard."""

from django.db import migrations

ABOUT = dict(
    name="Pastor Makore",
    role="Mwanzilishi wa Kesha la Usiku",
    role_en="Founder of Kesha la Usiku",
    verse_text="Neno lako ni taa ya miguu yangu,\nNa mwanga wa njia yangu.",
    verse_text_en="Your word is a lamp to my feet\nand a light to my path.",
    verse_ref="Zaburi 119:105",
    verse_ref_en="Psalm 119:105",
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
SERVICES = [
    ("book", "Ibada ya kila usiku", "Nightly devotional"),
    ("mic", "Mahubiri na mafundisho", "Sermons and teaching"),
    ("family", "Ndoa na familia", "Marriage and family"),
    ("prayer", "Maombi na ushauri", "Prayer and counsel"),
]


def seed(apps, schema_editor):
    AboutPage = apps.get_model("catalog", "AboutPage")
    AboutService = apps.get_model("catalog", "AboutService")
    if AboutPage.objects.exists():
        return
    about = AboutPage.objects.create(pk=1, **ABOUT)
    for i, (icon, title, title_en) in enumerate(SERVICES):
        AboutService.objects.create(about=about, icon=icon, title=title, title_en=title_en, order=i)


class Migration(migrations.Migration):
    dependencies = [("catalog", "0007_about_page")]
    operations = [migrations.RunPython(seed, migrations.RunPython.noop)]
