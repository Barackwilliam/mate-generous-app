"""Audio upload in the admin: check the file, preview it, fill in its length.

When the admin picks a file, the browser plays it locally (nothing is sent
yet), reads its length into "audio duration seconds", and warns about a
wrong type or a file that is too big. After saving, the stored audio can be
played straight from the dashboard through a short-lived signed link.
"""

import os

from django import forms
from django.conf import settings
from django.utils.html import format_html
from django.utils.safestring import mark_safe
from unfold.widgets import UnfoldAdminFileFieldWidget

from .models import Content

AUDIO_EXTENSIONS = (".mp3", ".m4a", ".aac", ".ogg", ".oga", ".opus", ".wav")
AUDIO_ACCEPT = "audio/*," + ",".join(AUDIO_EXTENSIONS)


def max_audio_mb():
    return int(getattr(settings, "AUDIO_MAX_MB", 50))


_SCRIPT = """
<script>
(function () {
  var box = document.getElementById("%(box)s");
  if (!box) return;
  var input = box.closest("form").querySelector('input[type=file][name="%(name)s"]');
  var info = box.querySelector("[data-info]");
  var player = box.querySelector("audio[data-local]");
  var maxBytes = %(max_mb)d * 1024 * 1024;
  var allowed = %(exts)s;
  if (!input) return;
  function mins(s) { s = Math.round(s); return Math.floor(s / 60) + ":" + String(s %% 60).padStart(2, "0"); }
  input.addEventListener("change", function () {
    var f = input.files && input.files[0];
    if (!f) { player.hidden = true; info.textContent = ""; return; }
    var name = f.name.toLowerCase();
    var okType = allowed.some(function (e) { return name.endsWith(e); });
    var mb = (f.size / 1048576).toFixed(1);
    if (!okType) { info.className = "text-red-600 font-semibold"; info.textContent = "Aina hii haikubaliki. Tumia: " + allowed.join(", "); player.hidden = true; return; }
    if (f.size > maxBytes) { info.className = "text-red-600 font-semibold"; info.textContent = "Faili ni kubwa mno (" + mb + " MB). Kikomo ni %(max_mb)d MB: punguza ubora (mf. MP3 64-96 kbps mono)."; player.hidden = true; return; }
    info.className = "text-green-700 font-semibold";
    info.textContent = f.name + " · " + mb + " MB · inapima urefu...";
    player.src = URL.createObjectURL(f);
    player.hidden = false;
    player.onloadedmetadata = function () {
      if (isFinite(player.duration) && player.duration > 0) {
        var duration = document.getElementById("id_audio_duration_seconds");  // rendered after this widget
        if (duration) duration.value = Math.round(player.duration);
        info.textContent = f.name + " · " + mb + " MB · urefu " + mins(player.duration) + " (umejazwa wenyewe). Bonyeza Save kupakia.";
      }
    };
  });
  input.closest("form").addEventListener("submit", function () {
    if (input.files && input.files[0]) info.textContent = "Inapakia audio... usifunge ukurasa huu.";
  });
})();
</script>
"""


class AudioFileWidget(UnfoldAdminFileFieldWidget):
    def __init__(self, attrs=None):
        super().__init__(attrs={"accept": AUDIO_ACCEPT, **(attrs or {})})

    def render(self, name, value, attrs=None, renderer=None):
        html = super().render(name, value, attrs, renderer)
        box = f"audio-box-{name}"
        current = ""
        if value and getattr(value, "url", None):
            try:
                url = value.url
            except Exception:  # storage unreachable: keep the form usable
                url = ""
            if url:
                current = format_html(
                    '<div class="mb-2 text-sm">Audio iliyopo sasa: <b>{}</b></div>'
                    '<audio controls preload="none" src="{}" style="width:100%;max-width:520px"></audio>',
                    os.path.basename(value.name), url)
        script = _SCRIPT % {"box": box, "name": name, "max_mb": max_audio_mb(),
                            "exts": "[" + ",".join(f'"{e}"' for e in AUDIO_EXTENSIONS) + "]"}
        return format_html(
            '<div id="{}" class="flex flex-col gap-2">{}{}'
            '<div class="text-sm text-gray-500">MP3 au M4A, hadi {} MB. Urefu unajazwa wenyewe ukichagua faili.</div>'
            '<div data-info class="text-sm"></div>'
            '<audio data-local controls hidden style="width:100%;max-width:520px"></audio></div>{}',
            box, current, html, max_audio_mb(), mark_safe(script))  # fixed script; values are numbers and known strings


def audio_error(f):
    """Why an uploaded audio file is refused, or None when it is fine."""
    if not f.name.lower().endswith(AUDIO_EXTENSIONS):
        return f"Aina ya faili haikubaliki. Tumia: {', '.join(AUDIO_EXTENSIONS)}."
    if f.size > max_audio_mb() * 1024 * 1024:
        return f"Faili ni kubwa mno ({f.size / 1048576:.1f} MB). Kikomo ni {max_audio_mb()} MB."
    return None


# Plain Swahili for every field, so the form explains itself.
CONTENT_LABELS = {
    "title": "Kichwa cha ujumbe",
    "slug": "Kiungo (slug)",
    "kind": "Aina",
    "category": "Idara",
    "series": "Mfululizo (si lazima)",
    "order_in_series": "Nafasi ndani ya mfululizo",
    "author": "Mwandishi / Mhubiri",
    "topics": "Mada",
    "cover_image": "Picha ya juu",
    "scripture_reference": "Andiko la Biblia",
    "scripture_text": "Maneno ya andiko (si lazima)",
    "summary": "Muhtasari mfupi",
    "body": "Ujumbe wenyewe",
    "application": "Matumizi / Tafakari",
    "prayer": "Maombi (si lazima)",
    "audio_file": "Audio (si lazima)",
    "audio_url": "AU link ya audio iliyo mtandaoni",
    "audio_duration_seconds": "Urefu (sekunde)",
    "access_level": "Nani anasoma?",
    "price": "Bei ya kununua peke yake (TZS)",
    "share_excerpt": "Kipande cha kushiriki",
    "status": "Hali",
    "publish_at": "Lini uonekane kwenye app",
    "is_featured": "Weka mbele (featured)",
}
CONTENT_HELP = {
    "title": 'Kifupi na kinachovutia, mfano: "Mungu Hajakuacha".',
    "category": "Ujumbe utaonekana chini ya idara hii kwenye app.",
    "series": "Chagua tu kama ujumbe ni sehemu ya mfululizo (mfano: Biblia kwa Sauti).",
    "scripture_reference": "Mfano: Yohana 3:16",
    "body": "Andika au bandika ujumbe wenyewe hapa.",
    "cover_image": "Si lazima. Bila picha, app inatumia picha ya idara.",
    "slug": "Inajazwa yenyewe kutoka kichwa. Usiibadilishe baada ya kuchapisha.",
    "summary": "Si lazima: ukiacha tupu, inachukuliwa kutoka mwanzo wa ujumbe.",
    "publish_at": "Weka tarehe ya baadaye ili ujumbe ujitokeze wenyewe siku hiyo.",
    "status": "Rasimu haionekani kwenye app. Chagua 'Imechapishwa' ili ionekane (kuanzia tarehe iliyo juu).",
    "access_level": "Wote: kila mtu anasoma bure. Wanachama: wenye usajili tu.",
    "audio_duration_seconds": "Unajazwa wenyewe ukichagua faili.",
    "price": "Acha 0 kama hauuzwi peke yake.",
    "share_excerpt": "Si lazima: ukiacha tupu, andiko ndilo linashirikiwa.",
    "audio_file": "",
    "application": "Si lazima: jinsi msomaji anavyoweza kutumia ujumbe huu leo.",
    "audio_url": "Si lazima: tumia tu kama audio iko mtandaoni tayari badala ya kupakia faili.",
    "author": "Si lazima.",
    "kind": "Acha \"Ibada\" kwa ujumbe wa kawaida.",
    "order_in_series": "Kwa mfululizo tu: 1, 2, 3… huamua mpangilio.",
    "topics": "Si lazima: husaidia kutafuta.",
    "is_featured": "Ujumbe uliowekwa mbele unaonekana juu kwenye Home.",
}


class ContentAdminForm(forms.ModelForm):
    class Meta:
        model = Content
        fields = "__all__"
        widgets = {"audio_file": AudioFileWidget}
        labels = CONTENT_LABELS
        help_texts = CONTENT_HELP

    def clean_audio_file(self):
        f = self.cleaned_data.get("audio_file")
        if f and hasattr(f, "size") and getattr(f, "content_type", None) is not None:
            # A newly uploaded file (stored files have no content_type).
            error = audio_error(f)
            if error:
                raise forms.ValidationError(error)
        return f

    def clean(self):
        data = super().clean()
        if data.get("audio_file") and data.get("audio_url"):
            self.add_error("audio_url", "Chagua kimoja: pakia faili AU weka link, sio vyote viwili.")
        return data


def audio_fieldset_description():
    if settings.SUPABASE_S3_ENDPOINT:
        return "Audio inahifadhiwa kwenye Supabase Storage (bucket ya siri); app inapewa link ya muda tu."
    return ("ONYO: Supabase Storage haijawekwa kwenye server. Audio itahifadhiwa kwenye diski ya server "
            "na itapotea kila deploy. Weka vigezo vya SUPABASE_S3_* kwenye Render kwanza.")
