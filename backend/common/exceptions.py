from rest_framework import status
from rest_framework.views import exception_handler as drf_exception_handler


def exception_handler(exc, context):
    response = drf_exception_handler(exc, context)
    if response is None:
        return None
    code = getattr(exc, "default_code", "api_error")
    if hasattr(exc, "get_codes"):
        codes = exc.get_codes()
        if isinstance(codes, str):
            code = codes
    if response.status_code == status.HTTP_400_BAD_REQUEST and code == "api_error":
        code = "validation_error"
    message = getattr(exc, "detail", None)
    if not isinstance(message, str):
        message = "The request could not be completed."
    details = response.data if isinstance(response.data, (dict, list)) else {}
    response.data = {"error": {"code": code, "message": str(message), "details": details}}
    return response
