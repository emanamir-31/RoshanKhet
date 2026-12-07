from django.db import connection
from rest_framework import permissions, response, status, views
from rest_framework import serializers
from drf_spectacular.utils import extend_schema


class HealthSerializer(serializers.Serializer):
    status = serializers.CharField()


class HealthView(views.APIView):
    permission_classes = [permissions.AllowAny]
    authentication_classes = []
    throttle_classes = []

    @extend_schema(responses=HealthSerializer)
    def get(self, request):
        return response.Response({"status": "ok"})


class ReadinessView(views.APIView):
    permission_classes = [permissions.AllowAny]
    authentication_classes = []
    throttle_classes = []

    @extend_schema(responses={200: HealthSerializer, 503: HealthSerializer})
    def get(self, request):
        try:
            with connection.cursor() as cursor:
                cursor.execute("SELECT 1")
                cursor.fetchone()
        except Exception:
            return response.Response({"status": "not_ready"}, status=status.HTTP_503_SERVICE_UNAVAILABLE)
        return response.Response({"status": "ready"})
