from rest_framework import generics,permissions,response,views
from .models import PaymentTransaction
from .serializers import InitiateSerializer,CallbackSerializer,PaymentSerializer
from .services.payments import initiate,callback
from drf_spectacular.utils import extend_schema
class Initiate(views.APIView):
    @extend_schema(request=InitiateSerializer,responses=PaymentSerializer)
    def post(self,request): s=InitiateSerializer(data=request.data); s.is_valid(raise_exception=True); tx,provider=initiate(s.validated_data["order"],request.user,s.validated_data["test_scenario"]); return response.Response({"transaction":PaymentSerializer(tx).data,"provider_response":provider},status=201)
class Detail(generics.RetrieveAPIView):
    serializer_class=PaymentSerializer; lookup_field="public_id"; queryset=PaymentTransaction.objects.none()
    def get_queryset(self):
        qs=PaymentTransaction.objects.select_related("order","payer"); return qs if self.request.user.role=="ADMIN" else qs.filter(payer=self.request.user)
class Callback(views.APIView):
    permission_classes=[permissions.AllowAny]
    @extend_schema(request=CallbackSerializer,responses=PaymentSerializer)
    def post(self,request,provider): s=CallbackSerializer(data=request.data); s.is_valid(raise_exception=True); return response.Response(PaymentSerializer(callback(s.validated_data,request.headers,provider)).data)
