from django.contrib import admin
from .models import MarketplaceRating,Feedback,Report
@admin.register(MarketplaceRating)
class RatingAdmin(admin.ModelAdmin): list_display=("order","reviewer","reviewed_user","score","created_at"); search_fields=("reviewer__email","reviewed_user__email"); list_filter=("score",)
@admin.register(Feedback)
class FeedbackAdmin(admin.ModelAdmin): list_display=("subject","user","category","status","created_at"); search_fields=("subject","message","user__email"); list_filter=("category","status")
@admin.register(Report)
class ReportAdmin(admin.ModelAdmin): list_display=("reason","reporter","target_type","status","created_at"); search_fields=("reason","details","reporter__email"); list_filter=("target_type","status")
