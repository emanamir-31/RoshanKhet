import uuid
from django.contrib.auth.models import AbstractUser, BaseUserManager
from django.db import models
from django.db.models.functions import Lower
class UserManager(BaseUserManager):
    def create_user(self, email, password=None, **extra):
        if not email: raise ValueError("Email is required.")
        email = self.normalize_email(email).lower()
        if extra.get("phone")=="": extra["phone"]=None
        user = self.model(email=email, **extra); user.set_password(password); user.save(using=self._db); return user
    def create_superuser(self, email, password=None, **extra):
        extra.update(is_staff=True, is_superuser=True, role=User.Role.SUPER_ADMIN)
        return self.create_user(email, password, **extra)
class User(AbstractUser):
    class Role(models.TextChoices):
        FARMER = "FARMER", "Farmer"
        BUYER = "BUYER", "Buyer"
        ADMIN = "ADMIN", "Admin"
        SUPER_ADMIN = "SUPER_ADMIN", "Super Admin"
        EXPERT = "EXPERT", "Expert"
    public_id = models.UUIDField(default=uuid.uuid4, unique=True, editable=False)
    firebase_uid = models.CharField(max_length=128, unique=True, null=True, blank=True, db_index=True)
    username = None
    email = models.EmailField(unique=True)
    full_name = models.CharField(max_length=150)
    phone = models.CharField(max_length=30, blank=True, null=True, unique=True)
    email_verified = models.BooleanField(default=False)
    profile_image = models.ImageField(upload_to="profiles/", blank=True)
    role = models.CharField(max_length=20, choices=Role, default=Role.FARMER)
    city = models.CharField(max_length=100, blank=True); district = models.CharField(max_length=100, blank=True); province = models.CharField(max_length=100, blank=True); country = models.CharField(max_length=100, default="Pakistan")
    latitude = models.DecimalField(max_digits=9, decimal_places=6, null=True, blank=True); longitude = models.DecimalField(max_digits=9, decimal_places=6, null=True, blank=True)
    last_seen = models.DateTimeField(null=True, blank=True)
    created_at = models.DateTimeField(auto_now_add=True); updated_at = models.DateTimeField(auto_now=True)
    USERNAME_FIELD = "email"; REQUIRED_FIELDS = ["full_name"]
    objects = UserManager()
    def __str__(self): return self.email
    class Meta: constraints=[models.UniqueConstraint(Lower("email"),name="unique_user_email_case_insensitive")]
