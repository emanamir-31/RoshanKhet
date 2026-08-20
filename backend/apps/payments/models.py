import uuid
from django.conf import settings
from django.db import models
from apps.orders.models import Order
class PaymentTransaction(models.Model):
    class Status(models.TextChoices): PENDING="PENDING","Pending"; PROCESSING="PROCESSING","Processing"; SUCCESS="SUCCESS","Success"; FAILED="FAILED","Failed"; CANCELLED="CANCELLED","Cancelled"
    public_id=models.UUIDField(default=uuid.uuid4,unique=True,editable=False); order=models.ForeignKey(Order,on_delete=models.PROTECT,related_name="payments"); payer=models.ForeignKey(settings.AUTH_USER_MODEL,on_delete=models.PROTECT,related_name="payments"); amount=models.DecimalField(max_digits=14,decimal_places=2); currency=models.CharField(max_length=3,default="PKR"); provider=models.CharField(max_length=50); provider_reference=models.CharField(max_length=150,unique=True); status=models.CharField(max_length=12,choices=Status,default=Status.PENDING); failure_reason=models.TextField(blank=True); provider_metadata=models.JSONField(default=dict,blank=True); created_at=models.DateTimeField(auto_now_add=True); updated_at=models.DateTimeField(auto_now=True); completed_at=models.DateTimeField(null=True,blank=True)
    class Meta: ordering=("-created_at",); constraints=[models.CheckConstraint(condition=models.Q(amount__gte=0),name="payment_amount_nonnegative"),models.UniqueConstraint(fields=("order",),condition=models.Q(status="SUCCESS"),name="one_successful_payment_per_order")]; indexes=[models.Index(fields=("order","status"),name="payment_order_status_idx")]
