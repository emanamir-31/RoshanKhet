from django.urls import path
from .views import PriceList,CurrentPrices,History,Commodities,Markets,Compare,PriceWatchViewSet
urlpatterns=[path("",PriceList.as_view()),path("current/",CurrentPrices.as_view()),path("compare/",Compare.as_view()),path("history/",History.as_view()),path("commodities/",Commodities.as_view()),path("markets/",Markets.as_view()),path("watches/",PriceWatchViewSet.as_view({"get":"list","post":"create"})),path("watches/<int:pk>/",PriceWatchViewSet.as_view({"patch":"partial_update","delete":"destroy"}))]
