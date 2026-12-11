from decimal import Decimal
from datetime import timedelta
import uuid

from django.test import TestCase, override_settings
from rest_framework.test import APIClient
from django.utils import timezone

from accounts.models import User
from businesses.models import Business, Membership
from .models import Product, PurchaseOrder, PurchaseOrderLine, StockMovement, StockTransfer, Supplier
from .services import InventoryError, create_transfer, record_movement, receive_transfer
from .services import cancel_transfer
from .services import build_reorder_radar_item


@override_settings(PASSWORD_HASHERS=["django.contrib.auth.hashers.MD5PasswordHasher"])
class InventoryRulesTests(TestCase):
    def setUp(self):
        self.owner = User.objects.create_user(email="owner@example.test", password="LongPassword!2026")
        self.cashier = User.objects.create_user(email="cashier@example.test", password="LongPassword!2026")
        self.other = User.objects.create_user(email="other@example.test", password="LongPassword!2026")
        self.shop = Business.objects.create(name="Boutique A", owner=self.owner)
        self.shop_b = Business.objects.create(name="Boutique B", owner=self.owner)
        Membership.objects.create(business=self.shop, user=self.owner, role=Membership.Role.OWNER)
        Membership.objects.create(business=self.shop_b, user=self.owner, role=Membership.Role.OWNER)
        Membership.objects.create(business=self.shop, user=self.cashier, role=Membership.Role.CASHIER)
        self.product = Product.objects.create(
            business=self.shop, name="Boisson", purchase_unit="carton", base_unit="bouteille",
            units_per_purchase=12, purchase_price=6000, sale_price=750, reorder_level=12,
        )
        self.destination_product = Product.objects.create(
            business=self.shop_b, name="Boisson", purchase_unit="carton", base_unit="bouteille",
            units_per_purchase=12, purchase_price=6000, sale_price=750,
        )

    def test_purchase_unit_converts_to_base_and_sale_cannot_make_negative_stock(self):
        movement, created = record_movement(
            user=self.owner, business_id=self.shop.pk, product_id=self.product.pk,
            movement_type=StockMovement.Type.IN, quantity="2", unit="carton",
        )
        self.assertTrue(created)
        self.assertEqual(movement.quantity_delta, Decimal("24"))
        sale, _ = record_movement(
            user=self.cashier, business_id=self.shop.pk, product_id=self.product.pk,
            movement_type=StockMovement.Type.SALE, quantity="3", unit="bouteille",
        )
        self.assertEqual(sale.quantity_delta, Decimal("-3"))
        self.assertEqual(sale.unit_price, Decimal("750.00"))
        client = APIClient()
        client.force_authenticate(self.owner)
        dashboard = client.get(f"/api/inventory/dashboard/?business_id={self.shop.pk}")
        self.assertEqual(dashboard.status_code, 200)
        self.assertEqual(dashboard.data["sales_revenue_30d"], "2250.00")
        self.assertEqual(dashboard.data["gross_profit_estimate_30d"], "750.00")
        with self.assertRaises(InventoryError):
            record_movement(
                user=self.cashier, business_id=self.shop.pk, product_id=self.product.pk,
                movement_type=StockMovement.Type.SALE, quantity="22", unit="bouteille",
            )

    def test_reorder_radar_withholds_forecast_when_sales_history_is_short(self):
        self.product.stock = Decimal("0")
        from django.utils import timezone
        item = build_reorder_radar_item(self.product, {}, timezone.localdate())
        self.assertIsNotNone(item)
        self.assertEqual(item["confidence"], "insufficient")
        self.assertIsNone(item["stockout_in_days"])
        self.assertEqual(item["recommended_packages"], 2)

    def test_purchase_order_only_updates_stock_when_received_and_only_once(self):
        client = APIClient()
        client.force_authenticate(self.owner)
        supplier = client.post("/api/inventory/suppliers/", {
            "business_id": self.shop.pk, "name": "Grossiste A", "lead_time_days": 4,
        }, format="json")
        self.assertEqual(supplier.status_code, 201)
        self.assertEqual(supplier.data["lead_time_days"], 4)
        created = client.post("/api/inventory/purchase-orders/", {
            "business_id": self.shop.pk, "supplier_id": supplier.data["id"],
            "lines": [{"product_id": self.product.pk, "packages": 2}],
        }, format="json")
        self.assertEqual(created.status_code, 201)
        self.assertEqual(created.data["status"], "draft")
        self.assertEqual(created.data["total"], "12000.00")
        sent = client.post(f"/api/inventory/purchase-orders/{created.data['id']}/order/", {}, format="json")
        self.assertEqual(sent.data["status"], "ordered")
        self.assertEqual(self.product.movements.count(), 0)
        received = client.post(f"/api/inventory/purchase-orders/{created.data['id']}/receive/", {}, format="json")
        self.assertEqual(received.data["status"], "received")
        self.assertEqual(self.product.movements.get().quantity_delta, Decimal("24.000"))
        duplicate = client.post(f"/api/inventory/purchase-orders/{created.data['id']}/receive/", {}, format="json")
        self.assertEqual(duplicate.status_code, 400)
        self.assertEqual(self.product.movements.count(), 1)

    def test_purchase_orders_cannot_use_another_business_supplier(self):
        client = APIClient()
        client.force_authenticate(self.owner)
        supplier = client.post("/api/inventory/suppliers/", {
            "business_id": self.shop_b.pk, "name": "Autre boutique",
        }, format="json")
        rejected = client.post("/api/inventory/purchase-orders/", {
            "business_id": self.shop.pk, "supplier_id": supplier.data["id"],
            "lines": [{"product_id": self.product.pk, "packages": 1}],
        }, format="json")
        self.assertEqual(rejected.status_code, 400)

    def test_dashboard_exposes_reorder_radar_with_explainable_forecast(self):
        from datetime import timedelta
        from django.utils import timezone
        from .services import record_movement

        record_movement(user=self.owner, business_id=self.shop.pk, product_id=self.product.pk,
                        movement_type=StockMovement.Type.IN, quantity="1", unit="carton")
        today = timezone.localdate()
        for day_offset in (1, 3, 5, 8, 11):
            movement, _ = record_movement(
                user=self.owner, business_id=self.shop.pk, product_id=self.product.pk,
                movement_type=StockMovement.Type.SALE, quantity="1", unit="bouteille",
            )
            StockMovement.objects.filter(pk=movement.pk).update(
                created_at=timezone.now() - timedelta(days=day_offset)
            )
        client = APIClient()
        client.force_authenticate(self.owner)
        response = client.get(f"/api/inventory/dashboard/?business_id={self.shop.pk}")
        self.assertEqual(response.status_code, 200)
        item = next(row for row in response.data["reorder_radar"] if row["product_id"] == self.product.pk)
        self.assertEqual(item["confidence"], "medium")
        self.assertIsNotNone(item["stockout_in_days"])
        self.assertEqual(item["recommended_packages"], 2)
        self.assertTrue(item["reason"])
        self.assertEqual(
            response.data["sales_last_7_days"],
            ["0.00", "750.00", "0.00", "750.00", "0.00", "750.00", "0.00"],
        )
        self.assertEqual(response.data["sales_previous_7_days"], "1500.00")
        self.assertEqual(response.data["sales_trend_percent_7d"], "50.00")

    def test_offline_retry_is_idempotent_and_conflicting_reuse_is_rejected(self):
        key = uuid.uuid4()
        kwargs = dict(user=self.owner, business_id=self.shop.pk, product_id=self.product.pk,
                      movement_type=StockMovement.Type.IN, quantity="1", unit="carton", client_id=key)
        first, created = record_movement(**kwargs)
        retry, created_again = record_movement(**kwargs)
        self.assertTrue(created)
        self.assertFalse(created_again)
        self.assertEqual(first.pk, retry.pk)
        self.assertEqual(StockMovement.objects.filter(client_id=key).count(), 1)
        with self.assertRaises(InventoryError):
            record_movement(**{**kwargs, "quantity": "2"})

    def test_role_cannot_record_adjustment_as_cashier(self):
        with self.assertRaises(InventoryError):
            record_movement(user=self.cashier, business_id=self.shop.pk, product_id=self.product.pk,
                            movement_type=StockMovement.Type.ADJUSTMENT, quantity="1",
                            unit="bouteille", adjustment_direction="increase")

    def test_cashier_api_hides_costs_margins_and_purchasing_details(self):
        record_movement(user=self.owner, business_id=self.shop.pk, product_id=self.product.pk,
                        movement_type=StockMovement.Type.IN, quantity="1", unit="carton")
        record_movement(user=self.cashier, business_id=self.shop.pk, product_id=self.product.pk,
                        movement_type=StockMovement.Type.SALE, quantity="1", unit="bouteille")
        client = APIClient()
        client.force_authenticate(self.cashier)

        products = client.get(f"/api/inventory/products/?business_id={self.shop.pk}")
        self.assertEqual(products.status_code, 200)
        self.assertNotIn("purchase_price", products.data[0])

        movements = client.get(f"/api/inventory/movements/?business_id={self.shop.pk}")
        self.assertEqual(movements.status_code, 200)
        self.assertTrue(movements.data)
        self.assertNotIn("unit_cost", movements.data[0])

        dashboard = client.get(f"/api/inventory/dashboard/?business_id={self.shop.pk}")
        self.assertEqual(dashboard.status_code, 200)
        for key in ("stock_value_estimate", "sales_revenue_30d", "gross_profit_estimate_30d",
                    "sales_last_7_days", "sales_previous_7_days", "sales_trend_percent_7d"):
            self.assertNotIn(key, dashboard.data)
        self.assertTrue(dashboard.data["reorder_radar"])
        for item in dashboard.data["reorder_radar"]:
            for key in ("recommended_amount", "supplier_id", "supplier_name", "supplier_lead_time_days"):
                self.assertNotIn(key, item)

        for endpoint in ("suppliers", "purchase-orders", "audit"):
            response = client.get(f"/api/inventory/{endpoint}/?business_id={self.shop.pk}")
            self.assertEqual(response.status_code, 403, endpoint)

        self.client.force_login(self.cashier)
        page = self.client.get(f"/?business={self.shop.pk}")
        self.assertEqual(page.status_code, 200)
        self.assertNotContains(page, "VENTES · 30 JOURS")
        self.assertNotContains(page, "MARGE BRUTE ESTIMÉE")
        self.assertNotContains(page, "VALEUR DU STOCK")
        self.assertEqual(self.client.get(f"/reapprovisionnement/?business={self.shop.pk}").status_code, 403)
        self.assertEqual(self.client.get(f"/historique/?business={self.shop.pk}").status_code, 403)

    def test_transfer_removes_source_then_adds_destination_only_on_receipt(self):
        record_movement(user=self.owner, business_id=self.shop.pk, product_id=self.product.pk,
                        movement_type=StockMovement.Type.IN, quantity="2", unit="carton")
        transfer = create_transfer(
            user=self.owner, source_business_id=self.shop.pk, destination_business_id=self.shop_b.pk,
            lines=[{"source_product_id": self.product.pk,
                    "destination_product_id": self.destination_product.pk, "quantity": "6"}],
        )
        self.assertEqual(transfer.status, StockTransfer.Status.IN_TRANSIT)
        self.assertEqual(sum((m.quantity_delta for m in self.product.movements.all()), Decimal("0")), Decimal("18"))
        received = receive_transfer(user=self.owner, transfer_id=transfer.pk)
        self.assertEqual(received.status, StockTransfer.Status.RECEIVED)
        self.assertEqual(sum((m.quantity_delta for m in self.destination_product.movements.all()), Decimal("0")), Decimal("6"))
        with self.assertRaises(InventoryError):
            receive_transfer(user=self.owner, transfer_id=transfer.pk)

    def test_api_scopes_products_to_member_business(self):
        client = APIClient()
        client.force_authenticate(self.other)
        response = client.get(f"/api/inventory/products/?business_id={self.shop.pk}")
        self.assertEqual(response.status_code, 403)

    def test_mobile_jwt_and_inventory_api_contract(self):
        client = APIClient()
        token_response = client.post(
            "/api/auth/token/",
            {"email": self.owner.email, "password": "LongPassword!2026"},
            format="json",
        )
        self.assertEqual(token_response.status_code, 200)
        client.credentials(
            HTTP_AUTHORIZATION=f"Bearer {token_response.data['access']}"
        )

        profile = client.get("/api/auth/me/")
        self.assertEqual(profile.status_code, 200)
        self.assertEqual(profile.data["email"], self.owner.email)

        businesses = client.get("/api/businesses/mine/")
        self.assertEqual(businesses.status_code, 200)
        self.assertEqual(businesses.data[0]["role"], Membership.Role.OWNER)

        products = client.get(
            f"/api/inventory/products/?business_id={self.shop.pk}&q=Boisson"
        )
        self.assertEqual(products.status_code, 200)
        self.assertEqual(products.data[0]["id"], self.product.pk)

        movement = client.post(
            "/api/inventory/movements/",
            {
                "business_id": self.shop.pk,
                "product_id": self.product.pk,
                "movement_type": "in",
                "quantity": "1",
                "unit": "carton",
                "note": "Contrat mobile",
                "client_id": str(uuid.uuid4()),
            },
            format="json",
        )
        self.assertEqual(movement.status_code, 201)
        self.assertEqual(movement.data["quantity_delta"], "12.000")

    def test_mobile_logout_revokes_refresh_token(self):
        client = APIClient()
        tokens = client.post(
            "/api/auth/token/",
            {"email": self.owner.email, "password": "LongPassword!2026"},
            format="json",
        )
        self.assertEqual(tokens.status_code, 200)
        client.credentials(
            HTTP_AUTHORIZATION=f"Bearer {tokens.data['access']}"
        )

        logout = client.post(
            "/api/auth/logout/",
            {"refresh": tokens.data["refresh"]},
            format="json",
        )
        self.assertEqual(logout.status_code, 205)

        refresh = client.post(
            "/api/auth/token/refresh/",
            {"refresh": tokens.data["refresh"]},
            format="json",
        )
        self.assertEqual(refresh.status_code, 401)

    def test_dashboard_and_pages_render_for_authenticated_member(self):
        client = self.client
        client.force_login(self.owner)
        for path in ["/", f"/produits/?business={self.shop.pk}", f"/journal/?business={self.shop.pk}",
                     f"/transferts/?business={self.shop.pk}", f"/historique/?business={self.shop.pk}",
                     f"/reapprovisionnement/?business={self.shop.pk}",
                     f"/fournisseurs/?business={self.shop.pk}", f"/commandes/?business={self.shop.pk}"]:
            response = client.get(path)
            self.assertEqual(response.status_code, 200, path)

    def test_web_supplier_purchase_and_receive_flow_updates_stock_once(self):
        client = self.client
        client.force_login(self.owner)
        supplier_response = client.post("/fournisseurs/", {
            "business_id": self.shop.pk, "name": "Grossiste Web", "phone": "01020304",
            "email": "grossiste@example.test", "lead_time_days": 3,
        })
        self.assertEqual(supplier_response.status_code, 302)
        supplier = Supplier.objects.get(business=self.shop, name="Grossiste Web")

        create_response = client.post("/commandes/", {
            "business_id": self.shop.pk, "supplier_id": supplier.pk,
            f"packages_{self.product.pk}": "2",
        })
        self.assertEqual(create_response.status_code, 302)
        order = PurchaseOrder.objects.get(business=self.shop, supplier=supplier)
        line = PurchaseOrderLine.objects.get(order=order, product=self.product)
        self.assertEqual(line.packages, 2)
        self.assertEqual(order.expected_at, timezone.localdate() + timedelta(days=3))
        self.assertEqual(self.product.movements.count(), 0)

        sent = client.post(f"/commandes/{order.pk}/order/")
        self.assertEqual(sent.status_code, 302)
        order.refresh_from_db()
        self.assertEqual(order.status, PurchaseOrder.Status.ORDERED)

        received = client.post(f"/commandes/{order.pk}/receive/")
        self.assertEqual(received.status_code, 302)
        order.refresh_from_db()
        self.assertEqual(order.status, PurchaseOrder.Status.RECEIVED)
        self.assertEqual(self.product.movements.get().quantity_delta, Decimal("24.000"))

        duplicate = client.post(f"/commandes/{order.pk}/receive/")
        self.assertEqual(duplicate.status_code, 302)
        self.assertEqual(self.product.movements.count(), 1)

    def test_cashier_sees_neither_management_links_nor_purchase_pages(self):
        self.client.force_login(self.cashier)
        dashboard = self.client.get(f"/?business={self.shop.pk}")
        self.assertEqual(dashboard.status_code, 200)
        self.assertContains(dashboard, "LE RAYON")
        self.assertNotContains(dashboard, "/commandes/?business=")
        self.assertNotContains(dashboard, "/fournisseurs/?business=")
        self.assertEqual(self.client.get(f"/commandes/?business={self.shop.pk}").status_code, 403)
        self.assertEqual(self.client.get(f"/fournisseurs/?business={self.shop.pk}").status_code, 403)

    def test_cancelled_transfer_returns_reserved_stock(self):
        record_movement(user=self.owner, business_id=self.shop.pk, product_id=self.product.pk,
                        movement_type=StockMovement.Type.IN, quantity="1", unit="carton")
        transfer = create_transfer(
            user=self.owner, source_business_id=self.shop.pk, destination_business_id=self.shop_b.pk,
            lines=[{"source_product_id": self.product.pk,
                    "destination_product_id": self.destination_product.pk, "quantity": "4"}],
        )
        cancelled = cancel_transfer(user=self.owner, transfer_id=transfer.pk)
        self.assertEqual(cancelled.status, StockTransfer.Status.CANCELLED)
        self.assertEqual(sum((m.quantity_delta for m in self.product.movements.all()), Decimal("0")), Decimal("12"))
        with self.assertRaises(InventoryError):
            receive_transfer(user=self.owner, transfer_id=transfer.pk)

    def test_registration_rejects_weak_password_and_creates_business_with_valid_password(self):
        client = APIClient()
        payload = {"email": "new@example.test", "password": "password", "first_name": "N", "last_name": "U", "business_name": "Nouvelle"}
        weak = client.post("/api/auth/register/", payload, format="json")
        self.assertEqual(weak.status_code, 400)
        payload["password"] = "LongSafePassword2026!"
        response = client.post("/api/auth/register/", payload, format="json")
        self.assertEqual(response.status_code, 201)
        self.assertTrue(Business.objects.filter(name="Nouvelle", owner__email="new@example.test").exists())

    def test_web_product_form_rejects_nonfinite_and_out_of_range_numbers(self):
        client = self.client
        client.force_login(self.owner)
        payload = {
            "business_id": self.shop.pk,
            "name": "Produit harness",
            "sku": "HARNESS-01",
            "category": "Tests",
            "purchase_unit": "carton",
            "base_unit": "unité",
            "units_per_purchase": "12",
            "purchase_price": "1000",
            "sale_price": "150",
            "reorder_level": "3",
        }
        invalid_values = ["NaN", "Infinity", "1e999", "-1", "not-a-number"]
        for field in ("units_per_purchase", "purchase_price", "sale_price", "reorder_level"):
            for value in invalid_values:
                with self.subTest(field=field, value=value):
                    response = client.post(
                        "/produits/ajouter/",
                        {**payload, field: value, "sku": f"{field[:4]}-{len(value)}-{value[:4]}"},
                    )
                    self.assertEqual(response.status_code, 200)
                    self.assertFalse(Product.objects.filter(name="Produit harness").exists())

    def test_cashier_cannot_create_product_through_web_form(self):
        client = self.client
        client.force_login(self.cashier)
        response = client.post(
            "/produits/ajouter/",
            {"business_id": self.shop.pk, "name": "Interdit"},
        )
        self.assertEqual(response.status_code, 403)
        self.assertFalse(Product.objects.filter(name="Interdit").exists())
