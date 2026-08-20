import logging
import time
import uuid


logger = logging.getLogger("api.request")


class RequestContextMiddleware:
    def __init__(self, get_response): self.get_response=get_response
    def __call__(self, request):
        request.correlation_id=request.headers.get("X-Request-ID",str(uuid.uuid4()))[:64]
        started=time.perf_counter()
        response=self.get_response(request)
        duration_ms=round((time.perf_counter()-started)*1000,2)
        user=getattr(request,"user",None)
        logger.info("request_complete",extra={"method":request.method,"path":request.path,"status_code":response.status_code,"duration_ms":duration_ms,"user_public_id":str(getattr(user,"public_id",""))})
        response["X-Request-ID"]=request.correlation_id
        return response
