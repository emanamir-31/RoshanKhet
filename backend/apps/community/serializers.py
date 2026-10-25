from rest_framework import serializers
from .models import CommunityPost,PostComment
from common.image_validation import validate_image
class CommentSerializer(serializers.ModelSerializer):
    content=serializers.CharField(max_length=5000)
    author=serializers.UUIDField(source="author.public_id",read_only=True); post=serializers.UUIDField(source="post.public_id",read_only=True)
    class Meta: model=PostComment; fields=("public_id","post","author","content","is_active","created_at","updated_at"); read_only_fields=("public_id","post","author","is_active","created_at","updated_at")
class PostSerializer(serializers.ModelSerializer):
    title=serializers.CharField(max_length=180)
    content=serializers.CharField(max_length=5000)
    author=serializers.UUIDField(source="author.public_id",read_only=True); like_count=serializers.IntegerField(read_only=True); comment_count=serializers.IntegerField(read_only=True)
    class Meta: model=CommunityPost; fields=("public_id","author","title","content","image","crop_type","topic","is_active","like_count","comment_count","created_at","updated_at"); read_only_fields=("public_id","author","is_active","created_at","updated_at")
    def validate_image(self,value): return validate_image(value)
