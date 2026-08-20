from django.contrib import admin
from django.contrib.auth.admin import UserAdmin
from .models import User
@admin.register(User)
class CustomUserAdmin(UserAdmin):
    model=User; ordering=("email",); list_display=("email","firebase_uid","full_name","role","is_active","created_at"); list_filter=("role","is_active","email_verified"); search_fields=("email","firebase_uid","full_name","phone")
    fieldsets=((None,{"fields":("email","password","firebase_uid","email_verified")}), ("Profile",{"fields":("public_id","full_name","phone","role","profile_image","city","district","province","country","latitude","longitude")}), ("Permissions",{"fields":("is_active","is_staff","is_superuser","groups","user_permissions")}), ("Dates",{"fields":("last_login","last_seen","date_joined","created_at","updated_at")}))
    readonly_fields=("public_id","firebase_uid","email_verified","last_seen","created_at","updated_at")
    add_fieldsets=((None,{"classes":("wide",),"fields":("email","full_name","password1","password2","role","is_staff")}),)
