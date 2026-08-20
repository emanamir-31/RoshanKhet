import uuid
from django.conf import settings
from django.db import models


class AdminAuditLog(models.Model):
    public_id=models.UUIDField(default=uuid.uuid4,unique=True,editable=False)
    actor=models.ForeignKey(settings.AUTH_USER_MODEL,on_delete=models.PROTECT,related_name="admin_audit_logs")
    action=models.CharField(max_length=80)
    target_type=models.CharField(max_length=80)
    target_public_id=models.CharField(max_length=128)
    metadata=models.JSONField(default=dict,blank=True)
    created_at=models.DateTimeField(auto_now_add=True)
    class Meta:
        ordering=("-created_at",)
        indexes=[models.Index(fields=("target_type","target_public_id","created_at"),name="admin_audit_target_idx"),models.Index(fields=("actor","created_at"),name="admin_audit_actor_idx")]
