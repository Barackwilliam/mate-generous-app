"""The content library.

Nothing here is hard-coded into the app: categories, series, home-screen
sections and content are all rows an administrator creates, renames, reorders,
publishes or archives from the dashboard. The Android app only renders what the
API returns, so new departments never need a new app release.
"""

from django.db import models
from django.db.models import Q
from django.utils import timezone
from django.utils.text import slugify

from .storage import private_storage, public_storage


class PublishStatus(models.TextChoices):
    DRAFT = "draft", "Rasimu"
    PUBLISHED = "published", "Imechapishwa"
    ARCHIVED = "archived", "Imehifadhiwa kando"


class AccessLevel(models.TextChoices):
    FREE = "free", "Bure kwa wote"
    SUBSCRIBER = "subscriber", "Wanachama (usajili wowote)"
    PREMIUM = "premium", "Premium pekee"


class SlugMixin(models.Model):
    slug_source = "title"

    class Meta:
        abstract = True

    def save(self, *args, **kwargs):
        if not self.slug:
            base = slugify(getattr(self, self.slug_source))[:200] or "item"
            slug, n = base, 2
            while type(self).objects.filter(slug=slug).exclude(pk=self.pk).exists():
                slug, n = f"{base}-{n}", n + 1
            self.slug = slug
        super().save(*args, **kwargs)


class Category(SlugMixin, models.Model):
    slug_source = "name"

    name = models.CharField(max_length=120)
    name_en = models.CharField("Name (English)", max_length=120, blank=True,
                               help_text="Shown when the app is in English. Empty → the Swahili name.")
    slug = models.SlugField(max_length=200, unique=True, blank=True)
    description = models.TextField(blank=True)
    description_en = models.TextField("Description (English)", blank=True)
    icon = models.CharField(max_length=60, blank=True, help_text="Material icon name, e.g. nights_stay")
    cover_image = models.ImageField(upload_to="categories/", storage=public_storage, blank=True)
    accent_color = models.CharField(max_length=7, blank=True, help_text="Hex colour, e.g. #1F3A5F")
    is_flagship = models.BooleanField(
        default=False,
        help_text="The flagship publication (Kesha la Usiku). Its latest message is Tonight's Message.",
    )
    order = models.PositiveIntegerField(default=0, db_index=True)
    status = models.CharField(max_length=10, choices=PublishStatus.choices, default=PublishStatus.PUBLISHED)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        verbose_name = "Idara"
        verbose_name_plural = "Idara"
        ordering = ["order", "name"]
        constraints = [
            models.UniqueConstraint(fields=["is_flagship"], condition=Q(is_flagship=True), name="one_flagship_category"),
        ]

    def __str__(self):
        return self.name


class Author(SlugMixin, models.Model):
    slug_source = "name"

    name = models.CharField(max_length=150)
    slug = models.SlugField(max_length=200, unique=True, blank=True)
    title = models.CharField(max_length=150, blank=True, help_text="e.g. Pastor, Elder")
    bio = models.TextField(blank=True)
    photo = models.ImageField(upload_to="authors/", storage=public_storage, blank=True)

    class Meta:
        verbose_name = "Mwandishi"
        verbose_name_plural = "Waandishi"
        ordering = ["name"]

    def __str__(self):
        return self.name


class Topic(SlugMixin, models.Model):
    slug_source = "name"

    name = models.CharField(max_length=80, unique=True)
    slug = models.SlugField(max_length=200, unique=True, blank=True)

    class Meta:
        verbose_name = "Mada"
        verbose_name_plural = "Mada"
        ordering = ["name"]

    def __str__(self):
        return self.name


class Series(SlugMixin, models.Model):
    category = models.ForeignKey(Category, on_delete=models.PROTECT, related_name="series")
    title = models.CharField(max_length=200)
    slug = models.SlugField(max_length=200, unique=True, blank=True)
    description = models.TextField(blank=True)
    cover_image = models.ImageField(upload_to="series/", storage=public_storage, blank=True)
    author = models.ForeignKey(Author, null=True, blank=True, on_delete=models.SET_NULL, related_name="series")
    access_level = models.CharField(
        max_length=12,
        choices=AccessLevel.choices,
        default=AccessLevel.FREE,
        help_text="Minimum access for every item in the series. An item can still require more.",
    )
    price = models.DecimalField(
        max_digits=10,
        decimal_places=0,
        null=True,
        blank=True,
        help_text="Set a TZS price to sell the whole series (e.g. a book) on its own. Leave empty if not for sale.",
    )
    order = models.PositiveIntegerField(default=0, db_index=True)
    status = models.CharField(max_length=10, choices=PublishStatus.choices, default=PublishStatus.PUBLISHED)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        verbose_name = "Mfululizo"
        verbose_name_plural = "Mifululizo"
        ordering = ["order", "title"]

    def __str__(self):
        return self.title


class ContentQuerySet(models.QuerySet):
    def published(self):
        """Visible to app users: published, release time reached, and nothing it sits in is archived."""
        return self.filter(
            status=PublishStatus.PUBLISHED,
            publish_at__lte=timezone.now(),
            category__status=PublishStatus.PUBLISHED,
        ).filter(Q(series__isnull=True) | Q(series__status=PublishStatus.PUBLISHED))


class Content(SlugMixin, models.Model):
    class Kind(models.TextChoices):
        DEVOTIONAL = "devotional", "Ibada"
        ARTICLE = "article", "Makala / somo"
        SERMON = "sermon", "Hubiri"
        AUDIO = "audio", "Audio pekee"
        BOOK_CHAPTER = "book_chapter", "Sura ya kitabu"

    kind = models.CharField(max_length=20, choices=Kind.choices, default=Kind.DEVOTIONAL)
    title = models.CharField(max_length=200)
    slug = models.SlugField(max_length=200, unique=True, blank=True)
    category = models.ForeignKey(Category, on_delete=models.PROTECT, related_name="contents")
    series = models.ForeignKey(Series, null=True, blank=True, on_delete=models.SET_NULL, related_name="contents")
    order_in_series = models.PositiveIntegerField(default=0)
    author = models.ForeignKey(Author, null=True, blank=True, on_delete=models.SET_NULL, related_name="contents")
    topics = models.ManyToManyField(Topic, blank=True, related_name="contents")
    cover_image = models.ImageField(upload_to="content/", storage=public_storage, blank=True)

    scripture_reference = models.CharField(max_length=120, blank=True, help_text="e.g. Zaburi 30:5")
    scripture_text = models.TextField(blank=True)
    summary = models.TextField(blank=True, help_text="One or two lines shown on cards and in search.")
    body = models.TextField(blank=True, help_text="Main devotional text. Headings, quotes and images allowed.")
    application = models.TextField(blank=True, help_text="Practical application.")
    prayer = models.TextField(blank=True)

    audio_file = models.FileField(upload_to="audio/", storage=private_storage, blank=True,
                                  help_text="Stored in the private bucket; listeners get a short-lived link.")
    audio_url = models.URLField(blank=True, help_text="Use instead of uploading if the audio is hosted elsewhere.")
    audio_duration_seconds = models.PositiveIntegerField(null=True, blank=True)

    access_level = models.CharField("Nani anaweza kusoma", max_length=12, choices=AccessLevel.choices, default=AccessLevel.FREE)
    price = models.DecimalField(
        max_digits=10,
        decimal_places=0,
        null=True,
        blank=True,
        help_text="Set a TZS price to sell this item on its own. Leave empty if not for sale.",
    )
    share_excerpt = models.TextField(
        blank=True,
        help_text="The only text users may share. Premium items are never shared in full.",
    )

    status = models.CharField("Hali", max_length=10, choices=PublishStatus.choices, default=PublishStatus.DRAFT)
    publish_at = models.DateTimeField("Lini uonekane", default=timezone.now, db_index=True, help_text="Set a future time to schedule.")
    is_featured = models.BooleanField("Mbele", default=False)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    objects = ContentQuerySet.as_manager()

    class Meta:
        verbose_name = "Ujumbe"
        verbose_name_plural = "Jumbe"
        ordering = ["-publish_at"]
        indexes = [models.Index(fields=["status", "publish_at"])]

    def __str__(self):
        return self.title

    @property
    def effective_access_level(self):
        """The stricter of the item's own level and its series' level."""
        rank = {AccessLevel.FREE: 0, AccessLevel.SUBSCRIBER: 1, AccessLevel.PREMIUM: 2}
        own = self.access_level
        series_level = self.series.access_level if self.series_id else AccessLevel.FREE
        return own if rank[own] >= rank[series_level] else series_level

    @property
    def has_audio(self):
        return bool(self.audio_file or self.audio_url)

    def _neighbour(self, direction):
        """Next/previous item in reading order: within the series, otherwise within the category."""
        qs = Content.objects.published().exclude(pk=self.pk)
        if self.series_id:
            qs = qs.filter(series_id=self.series_id)
            keys = ["order_in_series", "publish_at", "id"]
        else:
            qs = qs.filter(category_id=self.category_id, series__isnull=True)
            keys = ["publish_at", "id"]

        op = "gt" if direction == "next" else "lt"
        condition = Q()
        for i, key in enumerate(keys):
            step = Q(**{f"{key}__{op}": getattr(self, key)})
            for earlier in keys[:i]:
                step &= Q(**{earlier: getattr(self, earlier)})
            condition |= step
        ordering = keys if direction == "next" else [f"-{k}" for k in keys]
        return qs.filter(condition).order_by(*ordering).first()

    def next_item(self):
        return self._neighbour("next")

    def previous_item(self):
        return self._neighbour("previous")


class HomeSection(models.Model):
    """One row on the home screen. Admins add, reorder and switch these off freely."""

    class Kind(models.TextChoices):
        CONTINUE_READING = "continue_reading", "Continue reading (signed-in users)"
        LATEST = "latest", "Latest messages"
        FEATURED = "featured", "Recommended / featured"
        CATEGORY = "category", "Latest from one category"
        SERIES_LIST = "series_list", "Popular series"
        AUDIO = "audio", "Latest audio"

    title = models.CharField(max_length=120)
    kind = models.CharField(max_length=20, choices=Kind.choices)
    category = models.ForeignKey(
        Category, null=True, blank=True, on_delete=models.CASCADE, help_text="Only for 'Latest from one category'."
    )
    limit = models.PositiveSmallIntegerField(default=10)
    order = models.PositiveIntegerField(default=0, db_index=True)
    is_active = models.BooleanField(default=True)

    class Meta:
        verbose_name = "Sehemu ya Home"
        verbose_name_plural = "Mpangilio wa Home"
        ordering = ["order", "id"]

    def __str__(self):
        return self.title


class AboutPage(models.Model):
    """The "Kuhusu Sisi" page of the app. There is exactly one (pk=1), edited in the dashboard."""

    photo = models.ImageField("Picha ya mchungaji", upload_to="about/", storage=public_storage, blank=True,
                              help_text="Picha ya mraba inapendeza zaidi (angalau 600×600). Bila picha, app inaonyesha picha iliyo ndani yake.")
    name = models.CharField("Jina", max_length=120, default="Pastor Makore")
    role = models.CharField("Cheo", max_length=160, blank=True, default="Mwanzilishi wa Kesha la Usiku")
    role_en = models.CharField("Cheo (English)", max_length=160, blank=True, default="Founder of Kesha la Usiku")
    verse_text = models.TextField("Andiko", blank=True)
    verse_text_en = models.TextField("Andiko (English)", blank=True)
    verse_ref = models.CharField("Kitabu na mstari", max_length=80, blank=True, help_text="Mf. Zaburi 119:105")
    verse_ref_en = models.CharField("Kitabu na mstari (English)", max_length=80, blank=True, help_text="Mf. Psalm 119:105")
    story = models.TextField("Hadithi yetu", blank=True)
    story_en = models.TextField("Hadithi yetu (English)", blank=True)
    vision = models.TextField("Maono yetu", blank=True)
    vision_en = models.TextField("Maono yetu (English)", blank=True)
    email = models.EmailField("Barua pepe", blank=True)
    phone = models.CharField("Namba ya simu", max_length=30, blank=True, help_text="Mf. +255 712 345 678")
    whatsapp = models.CharField("Namba ya WhatsApp", max_length=30, blank=True, help_text="Mf. +255 712 345 678. Ikiwa sawa na ya simu, iandike tena.")
    location = models.CharField("Mahali", max_length=160, blank=True)
    location_en = models.CharField("Mahali (English)", max_length=160, blank=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        verbose_name = "Kuhusu Sisi"
        verbose_name_plural = "Kuhusu Sisi"

    def __str__(self):
        return "Kuhusu Sisi"

    def save(self, *args, **kwargs):
        self.pk = 1
        super().save(*args, **kwargs)

    @classmethod
    def load(cls):
        return cls.objects.get_or_create(pk=1)[0]


class AboutService(models.Model):
    class Icon(models.TextChoices):
        BOOK = "book", "Kitabu (ibada)"
        MIC = "mic", "Kipaza sauti (mahubiri)"
        FAMILY = "family", "Familia"
        PRAYER = "prayer", "Mikono (maombi)"
        CHURCH = "church", "Kanisa"
        HEADPHONES = "headphones", "Sikiliza (audio)"
        SCHOOL = "school", "Mafundisho"
        HEART = "heart", "Moyo (ushauri)"
        GROUPS = "groups", "Watu (jamii)"
        EYE = "eye", "Jicho (unabii)"

    about = models.ForeignKey(AboutPage, on_delete=models.CASCADE, related_name="services")
    icon = models.CharField("Ikoni", max_length=20, choices=Icon.choices, default=Icon.BOOK)
    title = models.CharField("Huduma", max_length=60)
    title_en = models.CharField("Huduma (English)", max_length=60, blank=True)
    order = models.PositiveIntegerField("Mpangilio", default=0)

    class Meta:
        verbose_name = "Huduma"
        verbose_name_plural = "Tunachofanya"
        ordering = ["order", "id"]

    def __str__(self):
        return self.title
