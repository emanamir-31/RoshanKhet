import secrets
class OTPProvider:
    def send(self,user,code): raise NotImplementedError
class DevelopmentOTPProvider(OTPProvider):
    """Does not deliver messages; intended only for local development."""
    def send(self,user,code): return {"delivered":False,"detail":"OTP delivery provider is not configured."}
def generate_otp(): return f"{secrets.randbelow(1000000):06d}"
