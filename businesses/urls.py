from django.urls import path
from .views import MyBusinessesView

urlpatterns = [
    path("mine/", MyBusinessesView.as_view(), name="my-businesses"),
]
