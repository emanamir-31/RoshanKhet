from rest_framework import generics,permissions,response,views
from common.permissions import IsAdmin
from .models import PaymentTransaction
from .serializers import InitiateSerializer,CallbackSerializer,PaymentSerializer,ReceiptSerializer
from .services.payments import initiate,callback
from drf_spectacular.utils import extend_schema
from .services.methods import payment_methods
class Methods(views.APIView):
    def get(self,request): return response.Response({"methods":payment_methods()})
class Initiate(views.APIView):
    @extend_schema(request=InitiateSerializer,responses=PaymentSerializer)
    def post(self,request): s=InitiateSerializer(data=request.data); s.is_valid(raise_exception=True); tx,provider=initiate(s.validated_data["order"],request.user,s.validated_data.get("test_scenario"),s.validated_data.get("payment_method")); return response.Response({"transaction":PaymentSerializer(tx).data,"provider_response":provider},status=201)
class ListPayments(generics.ListAPIView):
    serializer_class=PaymentSerializer; permission_classes=[IsAdmin]
    queryset=PaymentTransaction.objects.select_related("order","payer").all().order_by("-created_at")
class Detail(generics.RetrieveAPIView):
    serializer_class=PaymentSerializer; lookup_field="public_id"; queryset=PaymentTransaction.objects.none()
    def get_queryset(self):
        qs=PaymentTransaction.objects.select_related("order","payer"); return qs if self.request.user.role in ("ADMIN","SUPER_ADMIN") or self.request.user.is_staff else qs.filter(payer=self.request.user)
class Receipt(Detail):
    serializer_class=ReceiptSerializer
    def get_queryset(self): return super().get_queryset().filter(status=PaymentTransaction.Status.SUCCESS)
class Callback(views.APIView):
    permission_classes=[permissions.AllowAny]
    @extend_schema(request=CallbackSerializer,responses=PaymentSerializer)
    def post(self,request,provider): s=CallbackSerializer(data=request.data); s.is_valid(raise_exception=True); return response.Response(PaymentSerializer(callback(s.validated_data,request.headers,provider)).data)
