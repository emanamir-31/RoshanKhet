from io import BytesIO

from PIL import Image

from apps.disease_detection.services.quality_validation import (
    CompositeImageScreeningProvider,
    UnavailableWheatRelevanceValidator,
    WheatRelevanceResult,
    WheatRelevanceValidator,
)


def detailed_image():
    output = BytesIO()
    image = Image.new("RGB", (64, 64))
    for x in range(64):
        for y in range(64):
            image.putpixel((x, y), ((x * 7) % 255, (y * 11) % 255, ((x + y) * 5) % 255))
    image.save(output, "PNG")
    output.seek(0)
    return output


class NotWheatValidator(WheatRelevanceValidator):
    def validate(self, image):
        return WheatRelevanceResult(False, confidence=0.97, model_version="test-binary-v1")


def test_unavailable_validator_never_claims_wheat():
    result = UnavailableWheatRelevanceValidator().validate(detailed_image())
    assert result.is_wheat is None
    assert result.confidence is None


def test_explicit_not_wheat_is_rejected_before_disease_classification():
    result = CompositeImageScreeningProvider(wheat_validator=NotWheatValidator()).screen(detailed_image())
    assert result.accepted is False
    assert result.wheat_validated is False
    assert result.rejection_code == "NOT_WHEAT"
