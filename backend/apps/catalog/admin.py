import json

from django.conf import settings
from django.contrib import admin, messages
from django.db import models
from django.http import JsonResponse
from django.shortcuts import get_object_or_404, redirect
from django.template.response import TemplateResponse
from django.urls import reverse
from unfold.decorators import action, display
from unfold.admin import ModelAdmin, TabularInline
from unfold.contrib.forms.widgets import WysiwygWidget
from unfold.widgets import UnfoldAdminTextareaWidget

from . import importer
from .admin_audio import AUDIO_ACCEPT, AUDIO_EXTENSIONS, ContentAdminForm, audio_error, audio_fieldset_description, max_audio_mb
from .models import AboutPage, AboutService, Author, Category, Content, HomeSection, PublishStatus, Series, Topic


class StatusActionsMixin:
    actions = ["publish", "archive"]

    @admin.action(description="Publish selected")
    def publish(self, request, queryset):
        n = queryset.update(status=PublishStatus.PUBLISHED)
        self.message_user(request, f"{n} published.", messages.SUCCESS)

    @admin.action(description="Archive selected")
    def archive(self, request, queryset):
        n = queryset.update(status=PublishStatus.ARCHIVED)
        self.message_user(request, f"{n} archived.", messages.SUCCESS)


class HasAudioFilter(admin.SimpleListFilter):
    title = "audio"
    parameter_name = "audio"

    def lookups(self, request, model_admin):
        return (("yes", "Ina audio"), ("no", "Haina audio"))

    def queryset(self, request, queryset):
        empty = models.Q(audio_file="") & models.Q(audio_url="")
        if self.value() == "yes":
            return queryset.exclude(empty)
        if self.value() == "no":
            return queryset.filter(empty)
        return queryset


@admin.register(Category)
class CategoryAdmin(StatusActionsMixin, ModelAdmin):
    list_display = ("name", "order", "status", "is_flagship")
    list_editable = ("order", "status")
    list_filter = ("status",)
    search_fields = ("name",)
    prepopulated_fields = {"slug": ("name",)}


@admin.register(Series)
class SeriesAdmin(StatusActionsMixin, ModelAdmin):
    list_display = ("title", "category", "access_level", "price", "order", "status")
    list_editable = ("order", "status")
    list_filter = ("category", "status", "access_level")
    search_fields = ("title",)
    prepopulated_fields = {"slug": ("title",)}
    autocomplete_fields = ("category", "author")


@admin.register(Author)
class AuthorAdmin(ModelAdmin):
    search_fields = ("name",)
    prepopulated_fields = {"slug": ("name",)}


@admin.register(Topic)
class TopicAdmin(ModelAdmin):
    search_fields = ("name",)
    prepopulated_fields = {"slug": ("name",)}


STATUS_COLORS = {PublishStatus.PUBLISHED: "success", PublishStatus.DRAFT: "warning", PublishStatus.ARCHIVED: "danger"}


@admin.register(Content)
class ContentAdmin(StatusActionsMixin, ModelAdmin):
    form = ContentAdminForm
    list_display = ("title_and_category", "status_badge", "publish_at", "audio_badge", "access_level", "is_featured")
    list_filter = ("status", "category", "kind", "access_level", "is_featured", HasAudioFilter)
    search_fields = ("title", "scripture_reference", "body")
    date_hierarchy = "publish_at"
    prepopulated_fields = {"slug": ("title",)}
    autocomplete_fields = ("category", "series", "author", "topics")
    formfield_overrides = {models.TextField: {"widget": WysiwygWidget}}
    list_select_related = ("category",)
    list_per_page = 30
    warn_unsaved_form = True
    actions_list = ["upload_audio", "import_json"]
    actions_row = ["row_upload_audio"]
    actions_detail = ["detail_upload_audio"]

    fieldsets = (
        ("Msingi", {"classes": ["tab"], "fields": (
            "title", "slug", "category", ("series", "order_in_series"), ("author", "kind"),
            "summary", "cover_image", "topics")}),
        ("Andiko na ujumbe", {"classes": ["tab"], "fields": (
            "scripture_reference", "scripture_text", "body", "application", "prayer")}),
        ("Audio", {"classes": ["tab"], "fields": ("audio_file", "audio_url", "audio_duration_seconds")}),
        ("Uchapishaji", {"classes": ["tab"], "fields": (
            ("status", "publish_at"), "is_featured", ("access_level", "price"), "share_excerpt")}),
    )

    def get_fieldsets(self, request, obj=None):
        return [(name, {**opts, "description": audio_fieldset_description()} if name == "Audio" else opts)
                for name, opts in super().get_fieldsets(request, obj)]

    # ---- list columns
    @display(description="Ujumbe", header=True, ordering="title")
    def title_and_category(self, obj):
        return obj.title, obj.category.name

    @display(description="Hali", ordering="status", label={v: c for v, c in STATUS_COLORS.items()})
    def status_badge(self, obj):
        return obj.status, obj.get_status_display()

    @display(description="Audio", label={"ndiyo": "success", "hapana": "warning"})
    def audio_badge(self, obj):
        return ("ndiyo", "Ina audio") if obj.has_audio else ("hapana", "Haina")

    def formfield_for_dbfield(self, db_field, request, **kwargs):
        # Plain text boxes for short fields; rich text only where formatting matters.
        if db_field.name in {"scripture_text", "summary", "share_excerpt"}:
            return db_field.formfield(widget=UnfoldAdminTextareaWidget(attrs={"rows": 3}), **kwargs)
        return super().formfield_for_dbfield(db_field, request, **kwargs)

    # ---- permissions for the custom pages
    def has_import_json_permission(self, request, obj=None):
        return request.user.has_perm("catalog.add_content")

    def has_upload_audio_permission(self, request, obj=None):
        return request.user.has_perm("catalog.change_content")

    # ---- "Pakia audio": choose a message, choose a file, upload with progress
    @action(description="Pakia audio", url_path="upload-audio/", permissions=["upload_audio"])
    def upload_audio(self, request):
        ajax = request.headers.get("x-requested-with") == "XMLHttpRequest"
        if request.method == "POST":
            content = Content.objects.filter(pk=request.POST.get("content")).first()
            f = request.FILES.get("audio_file")
            error = ("Chagua ujumbe kwanza (hatua 1)." if content is None
                     else "Chagua faili la audio (hatua 2)." if f is None else audio_error(f))
            if error:
                if ajax:
                    return JsonResponse({"ok": False, "error": error}, status=400)
                messages.error(request, error)
                return redirect(request.get_full_path())
            old = content.audio_file.name if content.audio_file else ""
            content.audio_file = f
            content.audio_url = ""
            duration = request.POST.get("duration", "")
            content.audio_duration_seconds = int(duration) if duration.isdigit() else None
            content.save()
            if old and old != content.audio_file.name:
                try:
                    content.audio_file.storage.delete(old)  # the replaced recording
                except Exception:  # never fail an upload over clean-up
                    pass
            text = f"Audio ya \u201c{content.title}\u201d imepakiwa. Wasikilizaji wataipata kwenye app sasa hivi."
            change_url = reverse("admin:catalog_content_change", args=[content.pk])
            if ajax:
                try:
                    url = content.audio_file.url
                except Exception:
                    url = ""
                return JsonResponse({"ok": True, "message": text, "change_url": change_url, "audio_url": url})
            messages.success(request, text)
            return redirect(change_url)

        selected = request.GET.get("content", "")
        context = {
            **self.admin_site.each_context(request),
            "title": "Pakia audio",
            "opts": self.model._meta,
            "contents": Content.objects.select_related("category").order_by("-publish_at"),
            "selected": int(selected) if selected.isdigit() else None,
            "storage_ready": bool(settings.SUPABASE_S3_ENDPOINT),
            "max_mb": max_audio_mb(),
            "accept": AUDIO_ACCEPT,
            "exts_json": json.dumps(list(AUDIO_EXTENSIONS)),
        }
        return TemplateResponse(request, "admin/catalog/upload_audio.html", context)

    @action(description="Audio", url_path="row-upload-audio", permissions=["upload_audio"])
    def row_upload_audio(self, request, object_id):
        return redirect(f"{reverse('admin:catalog_content_upload_audio')}?content={object_id}")

    @action(description="Pakia audio", url_path="detail-upload-audio", permissions=["upload_audio"])
    def detail_upload_audio(self, request, object_id):
        get_object_or_404(Content, pk=object_id)
        return redirect(f"{reverse('admin:catalog_content_upload_audio')}?content={object_id}")

    @action(description="Pakia jumbe nyingi (JSON)", url_path="import-json/", permissions=["import_json"])
    def import_json(self, request):
        reports, dry_run = [], False
        if request.method == "POST":
            dry_run = bool(request.POST.get("dry_run"))
            replace = bool(request.POST.get("replace_samples"))
            for i, f in enumerate(request.FILES.getlist("files")):
                try:
                    text = f.read().decode("utf-8-sig")
                except UnicodeDecodeError:
                    report = importer.Report(errors=["Faili si maandishi ya UTF-8 (hifadhi kama .json)."])
                else:
                    report = importer.load_text(text, replace_samples=replace and i == 0, dry_run=dry_run)
                reports.append((f.name, report))
            ok = [r for _, r in reports if not r.errors]
            if ok and not dry_run:
                messages.success(request, f"Imefanikiwa: faili {len(ok)} kati ya {len(reports)}.")
        context = {**self.admin_site.each_context(request), "reports": reports, "dry_run": dry_run,
                   "title": "Pakia maudhui (JSON)", "opts": self.model._meta}
        return TemplateResponse(request, "admin/catalog/import_content.html", context)


@admin.register(HomeSection)
class HomeSectionAdmin(ModelAdmin):
    list_display = ("title", "kind", "category", "limit", "order", "is_active")
    list_editable = ("order", "is_active", "limit")


class AboutServiceInline(TabularInline):
    model = AboutService
    extra = 0
    fields = ("icon", "title", "title_en", "order")
    tab = True
    verbose_name = "Huduma"
    verbose_name_plural = "Tunachofanya"


@admin.register(AboutPage)
class AboutPageAdmin(ModelAdmin):
    """One page only: the sidebar link opens it straight away for editing."""

    inlines = [AboutServiceInline]
    fieldsets = (
        ("Mchungaji", {"classes": ["tab"], "fields": ("photo", "name", "role", "role_en")}),
        ("Andiko", {"classes": ["tab"], "fields": ("verse_text", "verse_ref", "verse_text_en", "verse_ref_en")}),
        ("Hadithi na maono", {"classes": ["tab"], "fields": ("story", "story_en", "vision", "vision_en")}),
        ("Mawasiliano", {"classes": ["tab"], "description": "Sehemu ikiachwa wazi, haionekani kwenye app.",
                         "fields": ("email", "phone", "whatsapp", "location", "location_en")}),
    )

    def has_add_permission(self, request):
        return False

    def has_delete_permission(self, request, obj=None):
        return False

    def changelist_view(self, request, extra_context=None):
        return redirect("admin:catalog_aboutpage_change", AboutPage.load().pk)

    def change_view(self, request, object_id, form_url="", extra_context=None):
        extra_context = {**(extra_context or {}), "title": "Kuhusu Sisi", "subtitle": None}
        return super().change_view(request, object_id, form_url, extra_context)

    def response_change(self, request, obj):
        if "_continue" not in request.POST and "_addanother" not in request.POST:
            self.message_user(request, "Kuhusu Sisi imehifadhiwa. Wasomaji wataiona wakifungua app.", messages.SUCCESS)
            return redirect("admin:catalog_aboutpage_change", obj.pk)
        return super().response_change(request, obj)
