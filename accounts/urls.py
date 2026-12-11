from django.urls import path
from .views import LogoutView, MeView, RegisterView, csrf_token_view

urlpatterns = [
    path("register/", RegisterView.as_view(), name="register"),
    path("me/", MeView.as_view(), name="me"),
    path("logout/", LogoutView.as_view(), name="logout"),
    path("csrf/", csrf_token_view, name="csrf-token"),
]
