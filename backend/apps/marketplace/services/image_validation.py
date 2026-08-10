from pathlib import Path
from PIL import Image,UnidentifiedImageError
from django.conf import settings
from rest_framework.exceptions import ValidationError
ALLOWED_FORMATS={"JPEG","PNG","WEBP"}; ALLOWED_EXTENSIONS={".jpg",".jpeg",".png",".webp"}
def validate_listing_image(upload):
    maximum=getattr(settings,"MARKETPLACE_IMAGE_MAX_SIZE_MB",5)*1024*1024
    if not upload or upload.size<=0: raise ValidationError("A non-empty image is required.")
    if upload.size>maximum: raise ValidationError(f"Image must be no larger than {getattr(settings,'MARKETPLACE_IMAGE_MAX_SIZE_MB',5)} MB.")
    if Path(upload.name).suffix.lower() not in ALLOWED_EXTENSIONS: raise ValidationError("Supported image types are JPEG, PNG, and WebP.")
    try:
        image=Image.open(upload); image.verify(); fmt=image.format; upload.seek(0)
        if fmt not in ALLOWED_FORMATS: raise ValidationError("Supported image types are JPEG, PNG, and WebP.")
    except ValidationError: raise
    except (UnidentifiedImageError,OSError,ValueError): raise ValidationError("Uploaded file is not a decodable image.")
    return upload
