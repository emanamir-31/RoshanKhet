class PaymentProvider:
    name="base"
    def initiate_payment(self,transaction,test_scenario=None): raise NotImplementedError
    def verify_callback(self,payload,headers): raise NotImplementedError
    def get_status(self,provider_reference): raise NotImplementedError
