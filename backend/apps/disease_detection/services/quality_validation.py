from dataclasses import dataclass
@dataclass(frozen=True)
class ScreeningResult:
    accepted: bool; crop_detected: str="Wheat"; crop_confidence: float | None=0.97; rejection_code: str=""; rejection_reason: str=""
class ImageScreeningProvider:
    def screen(self,image) -> ScreeningResult: raise NotImplementedError
class DeterministicMockImageScreeningProvider(ImageScreeningProvider):
    """Development mock for unavailable blur/plant/wheat models; filename markers are deliberate test controls."""
    def screen(self,image):
        name=getattr(image,"name","").lower(); rejected={"blurry":("IMAGE_BLURRY","The image is too blurry. Retake the photo with the wheat leaf clearly in focus."),"nonplant":("NON_PLANT","No plant could be identified in this image."),"notwheat":("NOT_WHEAT","Wheat could not be identified in this image."),"lowconfidence":("LOW_CONFIDENCE","The image could not be classified with sufficient confidence.")}
        for marker,(code,message) in rejected.items():
            if marker in name: return ScreeningResult(False,rejection_code=code,rejection_reason=message)
        return ScreeningResult(True)
def get_screening_provider(): return DeterministicMockImageScreeningProvider()
