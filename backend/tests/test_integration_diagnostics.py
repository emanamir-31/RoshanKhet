from types import SimpleNamespace

import pytest
from rest_framework.test import APIRequestFactory, force_authenticate

from apps.admin_api.integrations import IntegrationStatus


@pytest.mark.parametrize("role", ["FARMER", "BUYER", "ADMIN"])
def test_diagnostics_deny_non_super_admin_without_running_probes(role):
    request = APIRequestFactory().post("/api/admin/integrations/")
    force_authenticate(request, user=SimpleNamespace(role=role, is_authenticated=True, is_superuser=False))
    assert IntegrationStatus.as_view()(request).status_code == 403


def test_diagnostics_configuration_does_not_disclose_secret(settings):
    settings.GEMINI_API_KEY = "private-test-key-never-return"
    request = APIRequestFactory().get("/api/admin/integrations/")
    force_authenticate(request, user=SimpleNamespace(role="SUPER_ADMIN", is_authenticated=True, pk=1))
    response = IntegrationStatus.as_view()(request)
    assert response.status_code == 200
    assert response.data["gemini_key_present"] is True
    assert settings.GEMINI_API_KEY not in str(response.data)
