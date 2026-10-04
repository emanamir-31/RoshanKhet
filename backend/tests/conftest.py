import pytest


@pytest.fixture(autouse=True)
def explicit_mock_providers_for_isolated_tests(settings):
    """Tests opt into deterministic providers; runtime development uses TFLite."""
    settings.AI_INFERENCE_PROVIDER = "mock"
    settings.ALLOW_MOCK_PROVIDERS = True
