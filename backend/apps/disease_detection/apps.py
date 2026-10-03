from django.apps import AppConfig


class DiseaseDetectionConfig(AppConfig):
    name = "apps.disease_detection"

    def ready(self):
        from . import checks  # noqa: F401
