import os
from locust import HttpUser, between, task


class RoshanKhetUser(HttpUser):
    wait_time=between(1,3)
    def on_start(self):
        token=os.environ.get("LOAD_TEST_FIREBASE_ID_TOKEN")
        if not token: raise RuntimeError("Use a short-lived Firebase test-user token in LOAD_TEST_FIREBASE_ID_TOKEN.")
        self.client.headers.update({"Authorization":f"Bearer {token}"})
    @task(3)
    def profile(self): self.client.get("/api/profiles/me/",name="profile")
    @task(5)
    def marketplace(self): self.client.get("/api/marketplace/listings/?page_size=20",name="marketplace")
    @task(4)
    def mandi(self): self.client.get("/api/market-prices/current/?page_size=20",name="mandi-current")
    @task(2)
    def orders(self): self.client.get("/api/orders/?page_size=20",name="orders")
    @task(2)
    def notifications(self): self.client.get("/api/notifications/?page_size=20",name="notifications")
    @task(3)
    def community(self): self.client.get("/api/community/posts/?page_size=20",name="community")
