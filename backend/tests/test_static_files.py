from django.conf import settings
from django.templatetags.static import static


def test_static_urls_are_root_relative():
    assert settings.STATIC_URL == "/static/"
    assert static("admin/css/base.css") == "/static/admin/css/base.css"
