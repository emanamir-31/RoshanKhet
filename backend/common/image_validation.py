from pathlib import Path

from django.conf import settings
from PIL import Image, UnidentifiedImageError
from rest_framework.exceptions import ValidationError


ALLOWED_FORMATS = {"JPEG", "PNG", "WEBP"}
ALLOWED_EXTENSIONS = {".jpg", ".jpeg", ".png", ".webp"}


def validate_image(upload, *, setting_name="MAX_IMAGE_SIZE_MB", minimum_dimension=8):
    if not upload or upload.size <= 0:
        raise ValidationError("A non-empty image is required.")
    limit_mb = getattr(settings, setting_name, 5)
    if upload.size > limit_mb * 1024 * 1024:
        raise ValidationError(f"Image must be no larger than {limit_mb} MB.")
    if Path(upload.name).suffix.lower() not in ALLOWED_EXTENSIONS:
        raise ValidationError("Supported image types are JPEG, PNG, and WebP.")
    try:
        image = Image.open(upload)
        image.verify()
        image_format = image.format
        upload.seek(0)
        decoded = Image.open(upload)
        if image_format not in ALLOWED_FORMATS:
            raise ValidationError("Supported image types are JPEG, PNG, and WebP.")
        if decoded.width < minimum_dimension or decoded.height < minimum_dimension:
            raise ValidationError("Image dimensions are too small.")
        upload.seek(0)
    except ValidationError:
        raise
    except (UnidentifiedImageError, OSError, ValueError) as exc:
        raise ValidationError("Uploaded file is not a decodable image.") from exc
    return upload
