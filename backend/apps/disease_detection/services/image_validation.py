from common.image_validation import validate_image

class RejectionCode:
    INVALID_IMAGE="INVALID_IMAGE"; UNSUPPORTED_FILE="UNSUPPORTED_FILE"; FILE_TOO_LARGE="FILE_TOO_LARGE"; IMAGE_BLURRY="IMAGE_BLURRY"; NON_PLANT="NON_PLANT"; NOT_WHEAT="NOT_WHEAT"; LOW_CONFIDENCE="LOW_CONFIDENCE"

class ImageValidationService:
    """Real basic file/decode validation. ML quality and crop checks live in the inference provider."""
    @staticmethod
    def validate(upload):
        return validate_image(upload, setting_name="DISEASE_IMAGE_MAX_SIZE_MB")
