from pathlib import Path
from PIL import Image,UnidentifiedImageError
from django.conf import settings
from rest_framework.exceptions import ValidationError

ALLOWED_FORMATS={"JPEG","PNG","WEBP"}; ALLOWED_EXTENSIONS={".jpg",".jpeg",".png",".webp"}
class RejectionCode:
    INVALID_IMAGE="INVALID_IMAGE"; UNSUPPORTED_FILE="UNSUPPORTED_FILE"; FILE_TOO_LARGE="FILE_TOO_LARGE"; IMAGE_BLURRY="IMAGE_BLURRY"; NON_PLANT="NON_PLANT"; NOT_WHEAT="NOT_WHEAT"; LOW_CONFIDENCE="LOW_CONFIDENCE"

class ImageValidationService:
    """Real basic file/decode validation. ML quality and crop checks live in the inference provider."""
    @staticmethod
    def validate(upload):
        if not upload or upload.size<=0: raise ValidationError("A non-empty image is required.",code=RejectionCode.INVALID_IMAGE)
        maximum=getattr(settings,"DISEASE_IMAGE_MAX_SIZE_MB",5)*1024*1024
        if upload.size>maximum: raise ValidationError(f"Image must be no larger than {getattr(settings,'DISEASE_IMAGE_MAX_SIZE_MB',5)} MB.",code=RejectionCode.FILE_TOO_LARGE)
        if Path(upload.name).suffix.lower() not in ALLOWED_EXTENSIONS: raise ValidationError("Supported image types are JPEG, PNG, and WebP.",code=RejectionCode.UNSUPPORTED_FILE)
        try:
            image=Image.open(upload); image.verify(); image_format=image.format; upload.seek(0)
            if image_format not in ALLOWED_FORMATS: raise ValidationError("Supported image types are JPEG, PNG, and WebP.",code=RejectionCode.UNSUPPORTED_FILE)
            decoded=Image.open(upload)
            if decoded.width<8 or decoded.height<8: raise ValidationError("Image dimensions are too small.",code=RejectionCode.INVALID_IMAGE)
            upload.seek(0)
        except ValidationError: raise
        except (UnidentifiedImageError,OSError,ValueError):
            raise ValidationError("Uploaded file is not a decodable image.",code=RejectionCode.INVALID_IMAGE)
        return upload
