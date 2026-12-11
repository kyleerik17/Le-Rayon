from django.core.cache import cache
from django.test import TestCase, override_settings
from rest_framework.test import APIClient

from .models import User


@override_settings(
    PASSWORD_HASHERS=["django.contrib.auth.hashers.MD5PasswordHasher"],
)
class PublicAuthenticationThrottleTests(TestCase):
    def setUp(self):
        cache.clear()
        self.user = User.objects.create_user(
            email="owner@example.test",
            password="LongPassword!2026",
        )
        self.client = APIClient()

    def tearDown(self):
        cache.clear()

    def test_login_attempts_are_limited_per_client(self):
        responses = [
            self.client.post(
                "/api/auth/token/",
                {"email": self.user.email, "password": "wrong-password"},
                format="json",
            )
            for _ in range(21)
        ]

        self.assertTrue(all(response.status_code == 401 for response in responses[:20]))
        self.assertEqual(responses[-1].status_code, 429)

    def test_account_creation_attempts_are_limited_per_client(self):
        responses = [
            self.client.post("/api/auth/register/", {}, format="json")
            for _ in range(6)
        ]

        self.assertTrue(all(response.status_code == 400 for response in responses[:5]))
        self.assertEqual(responses[-1].status_code, 429)
