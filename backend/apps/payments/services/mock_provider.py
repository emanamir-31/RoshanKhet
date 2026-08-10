from .base import PaymentProvider
class DeterministicMockPaymentProvider(PaymentProvider):
    """Development-only provider. Explicit SUCCESS/FAILED scenarios never contact a gateway."""
    name="mock"
    scenarios=("SUCCESS","FAILED")
    def initiate_payment(self,transaction,test_scenario=None):
        scenario=test_scenario or "SUCCESS"
        if scenario not in self.scenarios: raise ValueError("Unsupported mock payment scenario.")
        return {"status":scenario,"reference":transaction.provider_reference,"mock":True,"failure_reason":"Deterministic mock failure." if scenario=="FAILED" else ""}
    def verify_callback(self,payload,headers):
        scenario=payload.get("test_scenario") or ("SUCCESS" if payload.get("success") else "FAILED")
        return {"valid":scenario in self.scenarios,"reference":payload.get("reference"),"status":scenario,"failure_reason":"Deterministic mock failure." if scenario=="FAILED" else ""}
    def get_status(self,provider_reference): return {"reference":provider_reference,"status":"UNKNOWN","mock":True}
MockPaymentProvider=DeterministicMockPaymentProvider
