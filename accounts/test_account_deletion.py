from django.core.cache import cache
from django.test import TestCase, override_settings
from rest_framework.test import APIClient
from rest_framework_simplejwt.tokens import RefreshToken

from businesses.models import Business, Membership
from inventory.models import AuditLog, Product, StockMovement
from .models import User


@override_settings(PASSWORD_HASHERS=["django.contrib.auth.hashers.MD5PasswordHasher"])
class AccountDeletionApiTests(TestCase):
    def setUp(self):
        cache.clear()
        self.password = "LongPassword!2026"
        self.user = User.objects.create_user(
            email="owner@example.test",
            password=self.password,
        )
        self.client = APIClient()
        self.client.force_authenticate(self.user)

    def tearDown(self):
        cache.clear()

    def _delete(self, **overrides):
        payload = {
            "password": self.password,
            "confirm_email": self.user.email,
            "delete_business_data": True,
        }
        payload.update(overrides)
        return self.client.delete("/api/auth/me/", payload, format="json")

    def test_delete_removes_account_and_owned_business_data(self):
        business = Business.objects.create(name="Boutique", owner=self.user)
        Membership.objects.create(
            business=business,
            user=self.user,
            role=Membership.Role.OWNER,
        )
        product = Product.objects.create(
            business=business,
            name="Riz",
            sale_price=500,
        )
        StockMovement.objects.create(
            business=business,
            product=product,
            movement_type=StockMovement.Type.IN,
            quantity_delta=10,
            created_by=self.user,
        )

        response = self._delete()

        self.assertEqual(response.status_code, 204)
        self.assertFalse(User.objects.filter(pk=self.user.pk).exists())
        self.assertFalse(Business.objects.filter(pk=business.pk).exists())
        self.assertFalse(Product.objects.filter(pk=product.pk).exists())

    def test_delete_anonymizes_user_in_other_business_history(self):
        other_owner = User.objects.create_user(
            email="other@example.test",
            password=self.password,
        )
        business = Business.objects.create(name="Autre boutique", owner=other_owner)
        Membership.objects.create(
            business=business,
            user=other_owner,
            role=Membership.Role.OWNER,
        )
        Membership.objects.create(
            business=business,
            user=self.user,
            role=Membership.Role.CASHIER,
        )
        product = Product.objects.create(business=business, name="Huile", sale_price=1000)
        movement = StockMovement.objects.create(
            business=business,
            product=product,
            movement_type=StockMovement.Type.IN,
            quantity_delta=4,
            created_by=self.user,
        )
        audit = AuditLog.objects.create(
            business=business,
            actor=self.user,
            action="product.created",
            object_type="product",
            object_id=str(product.pk),
            description="Produit ajouté",
        )

        response = self._delete()

        self.assertEqual(response.status_code, 204)
        self.assertTrue(Business.objects.filter(pk=business.pk).exists())
        movement.refresh_from_db()
        audit.refresh_from_db()
        self.assertIsNone(movement.created_by)
        self.assertIsNone(audit.actor)
        self.assertFalse(Membership.objects.filter(user_id=self.user.pk).exists())

        self.client.force_authenticate(other_owner)
        history = self.client.get(
            "/api/inventory/audit/",
            {"business_id": business.pk},
        )
        self.assertEqual(history.status_code, 200)
        self.assertEqual(history.data[0]["actor"], "Compte supprimé")

    def test_wrong_password_does_not_delete_account(self):
        response = self._delete(password="wrong password")

        self.assertEqual(response.status_code, 400)
        self.assertTrue(User.objects.filter(pk=self.user.pk).exists())

    def test_confirmation_email_must_match_authenticated_account(self):
        response = self._delete(confirm_email="someone@example.test")

        self.assertEqual(response.status_code, 400)
        self.assertTrue(User.objects.filter(pk=self.user.pk).exists())

    def test_delete_requires_authentication(self):
        client = APIClient()

        response = client.delete(
            "/api/auth/me/",
            {
                "password": self.password,
                "confirm_email": self.user.email,
                "delete_business_data": True,
            },
            format="json",
        )

        self.assertEqual(response.status_code, 401)
        self.assertTrue(User.objects.filter(pk=self.user.pk).exists())

    def test_deleted_account_cannot_reuse_its_jwt(self):
        access_token = str(RefreshToken.for_user(self.user).access_token)
        self.client.force_authenticate(user=None)
        self.client.credentials(HTTP_AUTHORIZATION=f"Bearer {access_token}")

        response = self.client.delete(
            "/api/auth/me/",
            {
                "password": self.password,
                "confirm_email": self.user.email,
                "delete_business_data": True,
            },
            format="json",
        )
        after_deletion = self.client.get("/api/auth/me/")

        self.assertEqual(response.status_code, 204)
        self.assertEqual(after_deletion.status_code, 401)

    def test_shared_owned_business_must_be_transferred_first(self):
        teammate = User.objects.create_user(
            email="teammate@example.test",
            password=self.password,
        )
        business = Business.objects.create(name="Boutique partagée", owner=self.user)
        Membership.objects.create(business=business, user=self.user, role=Membership.Role.OWNER)
        Membership.objects.create(business=business, user=teammate, role=Membership.Role.MANAGER)

        response = self._delete()

        self.assertEqual(response.status_code, 409)
        self.assertTrue(User.objects.filter(pk=self.user.pk).exists())
        self.assertTrue(Business.objects.filter(pk=business.pk).exists())

    def test_business_with_cross_company_transfer_must_be_resolved_first(self):
        from inventory.models import StockTransfer

        other_owner = User.objects.create_user(
            email="other@example.test",
            password=self.password,
        )
        owned = Business.objects.create(name="Ma boutique", owner=self.user)
        other = Business.objects.create(name="Partenaire", owner=other_owner)
        Membership.objects.create(business=owned, user=self.user, role=Membership.Role.OWNER)
        StockTransfer.objects.create(
            source_business=owned,
            destination_business=other,
            created_by=self.user,
        )

        response = self._delete()

        self.assertEqual(response.status_code, 409)
        self.assertTrue(User.objects.filter(pk=self.user.pk).exists())
        self.assertTrue(Business.objects.filter(pk=owned.pk).exists())
