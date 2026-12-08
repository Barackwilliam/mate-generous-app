from django.conf import settings
from django.conf.urls.static import static
from django.contrib import admin
from django.http import JsonResponse
from django.urls import include, path
from rest_framework.routers import DefaultRouter

from apps.catalog import views as catalog
from apps.accounts.web import delete_account_page, privacy_page
from apps.payments import web as pay

admin.site.site_header = "Kesha la Usiku"
admin.site.site_title = "Kesha la Usiku"
admin.site.index_title = "Dashibodi"

router = DefaultRouter()
router.register("categories", catalog.CategoryViewSet, basename="category")
router.register("series", catalog.SeriesViewSet, basename="series")
router.register("topics", catalog.TopicViewSet, basename="topic")
router.register("contents", catalog.ContentViewSet, basename="content")

urlpatterns = [
    path("admin/", admin.site.urls),
    path("account/delete/", delete_account_page, name="delete-account-page"),
    path("faragha/", privacy_page, name="privacy-page"),
    path("privacy/", privacy_page),
    path("lipia/", pay.pay_page, name="pay-page"),
    path("lipia/anza/", pay.start, name="pay-start"),
    path("lipia/matokeo/", pay.result, name="pay-result"),
    path("lipia/ipn/", pay.ipn, name="pay-ipn"),
    path("lipia/toka/", pay.sign_out, name="pay-signout"),
    path("lipia/<str:reference>/", pay.checkout, name="pay-checkout"),
    path("lipia/<str:reference>/hali/", pay.status, name="pay-status"),
    path("health/", lambda request: JsonResponse({"ok": True})),
    path("api/home/", catalog.HomeView.as_view(), name="home"),
    path("api/about/", catalog.AboutView.as_view(), name="about"),
    path("api/share/<slug:slug>/", catalog.ShareLandingView.as_view(), name="share"),
    path("api/auth/", include("apps.accounts.urls")),
    path("api/library/", include("apps.library.urls")),
    path("api/subscriptions/", include("apps.subscriptions.urls")),
    path("api/payments/", include("apps.payments.urls")),
    path("api/", include(router.urls)),
]

if settings.DEBUG:
    urlpatterns += static(settings.MEDIA_URL, document_root=settings.MEDIA_ROOT)
