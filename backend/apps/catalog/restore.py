"""Bring back the trial audio series and the "Kuhusu Sisi" text (Dec 2026).

Migration 0009 removed them with the AI content; the user asked for them back.
The text comes from content/*.json; each item is linked to its audio file if
that file is still in the private bucket (the files were never deleted).
Safe to run again: existing items and edited About fields are left alone.
"""

import json
from pathlib import Path

from django.conf import settings

from . import importer
from .models import AboutPage, AboutService, Content
from .storage import private_storage

FILES = ["biblia-kwa-sauti.json", "filamu-ya-yesu.json"]

# slug -> (words that may appear in the uploaded file's name, seconds)
AUDIO = {
    "biblia-kwa-sauti-zaburi-91": (["zaburi-91", "zaburi_91", "psalms", "psalm"], 116),
    "biblia-kwa-sauti-wafilipi-4": (["wafilipi", "philippians"], 206),
    "biblia-kwa-sauti-wakolosai-4": (["wakolosai", "colossians"], 146),
    "biblia-kwa-sauti-ezekieli-3": (["ezekieli", "ezekiel"], 260),
    "biblia-kwa-sauti-ufunuo-17": (["ufunuo", "revelation"], 212),
    "biblia-kwa-sauti-mathayo-5-9": (["mathayo", "mathew", "matthew"], 13),
    "filamu-ya-yesu-kwa-sauti": (["filamu", "yesu", "jesus"], None),
}

ABOUT = dict(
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
SERVICES = [
    ("book", "Ibada ya kila usiku", "Nightly devotional"),
    ("mic", "Mahubiri na mafundisho", "Sermons and teaching"),
    ("family", "Ndoa na familia", "Marriage and family"),
    ("prayer", "Maombi na ushauri", "Prayer and counsel"),
]


def _audio_files():
    try:
        return private_storage().listdir("audio")[1]
    except Exception:  # bucket not set up, or no folder yet
        return []


def restore(log=print):
    folder = Path(settings.BASE_DIR) / "content"
    for name in FILES:
        report = importer.load(json.loads((folder / name).read_text(encoding="utf-8")))
        log(f"{name}: {report.summary()}")

    files = _audio_files()
    for slug, (words, seconds) in AUDIO.items():
        item = Content.objects.filter(slug=slug).first()
        if item is None or item.audio_file or item.audio_url:
            continue
        match = next((f for f in sorted(files) if any(w in f.lower() for w in words)), None)
        if match:
            item.audio_file.name = f"audio/{match}"
            item.audio_duration_seconds = item.audio_duration_seconds or seconds
            item.save(update_fields=["audio_file", "audio_duration_seconds"])
            log(f"{slug}: audio/{match}")
        else:
            log(f"{slug}: audio bado haijapakiwa")

    about = AboutPage.objects.filter(pk=1).first()
    if about:
        changed = [f for f, v in ABOUT.items() if not getattr(about, f)]
        for f in changed:
            setattr(about, f, ABOUT[f])
        if changed:
            about.save(update_fields=changed)
        if not about.services.exists():
            for i, (icon, title, title_en) in enumerate(SERVICES):
                AboutService.objects.create(about=about, icon=icon, title=title, title_en=title_en, order=i)
