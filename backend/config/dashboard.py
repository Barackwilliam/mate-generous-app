"""The admin home page: today's message, quick actions, numbers and to-do lists."""

from datetime import timedelta

from django.conf import settings
from django.db.models import Q
from django.utils import timezone

from apps.accounts.models import User
from apps.catalog.models import Content, PublishStatus

NO_AUDIO = Q(audio_file="") & Q(audio_url="")


def _greeting(now):
    hour = timezone.localtime(now).hour
    if hour < 12:
        return "Habari za asubuhi"
    if hour < 16:
        return "Habari za mchana"
    return "Habari za jioni"


def badge_missing_audio(request):
    n = Content.objects.filter(status=PublishStatus.PUBLISHED).filter(NO_AUDIO).count()
    return n or None


def dashboard_callback(request, context):
    now = timezone.now()
    contents = Content.objects.select_related("category")
    live = Content.objects.published()
    live_count = live.count()
    with_audio = live.exclude(NO_AUDIO).count()
    week_ago = now - timedelta(days=7)
    name = (request.user.full_name or "").split(" ")[0] if request.user.is_authenticated else ""

    context.update({
        "kd": {
            "greeting": _greeting(now),
            "name": name,
            "today": live.order_by("-publish_at").first(),
            "storage_ready": bool(settings.SUPABASE_S3_ENDPOINT),
            "stats": [
                {"icon": "article", "label": "Jumbe hewani", "value": live_count,
                 "hint": "Zinaonekana kwenye app sasa"},
                {"icon": "mic_off", "label": "Hazina audio", "value": live_count - with_audio,
                 "hint": "Bonyeza Pakia audio kuziongeza"},
                {"icon": "group", "label": "Wasomaji", "value": User.objects.filter(is_active=True, is_staff=False).count(),
                 "hint": f"+{User.objects.filter(date_joined__gte=week_ago, is_staff=False).count()} wiki hii"},
            ],
            "audio": {"done": with_audio, "total": live_count,
                      "percent": round(100 * with_audio / live_count) if live_count else 0},
            "needs_audio": list(contents.filter(status=PublishStatus.PUBLISHED).filter(NO_AUDIO)
                                .order_by("-publish_at")[:6]),
            "upcoming": list(contents.filter(status=PublishStatus.PUBLISHED, publish_at__gt=now)
                             .order_by("publish_at")[:5]),
            "recent": list(contents.order_by("-updated_at")[:5]),
        }
    })
    return context
