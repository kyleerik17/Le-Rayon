from decimal import Decimal

from django.conf import settings
from django.core.validators import MinValueValidator
from django.db import models
from django.db.models import Q

from businesses.models import Business


class Supplier(models.Model):
    business = models.ForeignKey(Business, on_delete=models.CASCADE, related_name="suppliers")
    name = models.CharField(max_length=160)
    phone = models.CharField(max_length=40, blank=True)
    email = models.EmailField(blank=True)
    lead_time_days = models.PositiveSmallIntegerField(default=0)
    is_active = models.BooleanField(default=True)

    class Meta:
        ordering = ["name"]
        constraints = [models.UniqueConstraint(fields=["business", "name"], name="unique_supplier_name_per_business")]

    def __str__(self):
        return self.name


class Product(models.Model):
    business = models.ForeignKey(Business, on_delete=models.CASCADE, related_name="products")
    supplier = models.ForeignKey(Supplier, on_delete=models.SET_NULL, null=True, blank=True, related_name="products")
    name = models.CharField(max_length=160)
    sku = models.CharField(max_length=64, blank=True)
    category = models.CharField(max_length=80, blank=True)
    purchase_unit = models.CharField(max_length=32, default="unité")
    base_unit = models.CharField(max_length=32, default="unité")
    units_per_purchase = models.DecimalField(max_digits=12, decimal_places=3, default=1, validators=[MinValueValidator(Decimal("0.001"))])
    purchase_price = models.DecimalField(max_digits=14, decimal_places=2, default=0, validators=[MinValueValidator(0)])
    sale_price = models.DecimalField(max_digits=14, decimal_places=2, default=0, validators=[MinValueValidator(0)])
    reorder_level = models.DecimalField(max_digits=14, decimal_places=3, default=0, validators=[MinValueValidator(0)])
    is_active = models.BooleanField(default=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        ordering = ["name"]
        constraints = [
            models.UniqueConstraint(fields=["business", "sku"], condition=~Q(sku=""), name="unique_business_product_sku"),
            models.CheckConstraint(condition=Q(units_per_purchase__gt=0), name="product_unit_factor_positive"),
            models.CheckConstraint(condition=Q(purchase_price__gte=0), name="product_purchase_price_nonnegative"),
            models.CheckConstraint(condition=Q(sale_price__gte=0), name="product_sale_price_nonnegative"),
            models.CheckConstraint(condition=Q(reorder_level__gte=0), name="product_reorder_level_nonnegative"),
        ]

    def __str__(self):
        return self.name


class StockMovement(models.Model):
    class Type(models.TextChoices):
        IN = "in", "Entrée"
        SALE = "sale", "Vente"
        LOSS = "loss", "Perte"
        ADJUSTMENT = "adjustment", "Ajustement"
        TRANSFER_OUT = "transfer_out", "Transfert sortant"
        TRANSFER_IN = "transfer_in", "Transfert entrant"
        TRANSFER_RETURN = "transfer_return", "Retour de transfert annulé"

    business = models.ForeignKey(Business, on_delete=models.CASCADE, related_name="stock_movements")
    product = models.ForeignKey(Product, on_delete=models.PROTECT, related_name="movements")
    movement_type = models.CharField(max_length=20, choices=Type.choices)
    quantity_delta = models.DecimalField(max_digits=14, decimal_places=3)
    unit_cost = models.DecimalField(max_digits=14, decimal_places=4, default=0)
    unit_price = models.DecimalField(max_digits=14, decimal_places=2, default=0)
    note = models.CharField(max_length=240, blank=True)
    client_id = models.UUIDField(null=True, blank=True)
    created_by = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.SET_NULL, null=True, blank=True, related_name="stock_movements")
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ["-created_at", "-id"]
        indexes = [models.Index(fields=["business", "-created_at"]), models.Index(fields=["product", "-created_at"])]
        constraints = [
            models.CheckConstraint(condition=~Q(quantity_delta=0), name="movement_delta_nonzero"),
            models.UniqueConstraint(fields=["business", "client_id"], condition=Q(client_id__isnull=False), name="unique_business_movement_client_id"),
        ]


class AuditLog(models.Model):
    business = models.ForeignKey(Business, on_delete=models.CASCADE, related_name="audit_entries")
    actor = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.SET_NULL, null=True, blank=True, related_name="audit_entries")
    action = models.CharField(max_length=48)
    object_type = models.CharField(max_length=48)
    object_id = models.CharField(max_length=64)
    description = models.CharField(max_length=240)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ["-created_at", "-id"]
        indexes = [models.Index(fields=["business", "-created_at"])]


class StockTransfer(models.Model):
    class Status(models.TextChoices):
        IN_TRANSIT = "in_transit", "En transit"
        RECEIVED = "received", "Réceptionné"
        CANCELLED = "cancelled", "Annulé"

    source_business = models.ForeignKey(Business, on_delete=models.PROTECT, related_name="transfers_sent")
    destination_business = models.ForeignKey(Business, on_delete=models.PROTECT, related_name="transfers_received")
    status = models.CharField(max_length=16, choices=Status.choices, default=Status.IN_TRANSIT)
    note = models.CharField(max_length=240, blank=True)
    created_by = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.SET_NULL, null=True, blank=True, related_name="transfers_created")
    received_by = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.SET_NULL, related_name="transfers_received_by", null=True, blank=True)
    cancelled_by = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.SET_NULL, related_name="transfers_cancelled", null=True, blank=True)
    created_at = models.DateTimeField(auto_now_add=True)
    received_at = models.DateTimeField(null=True, blank=True)
    cancelled_at = models.DateTimeField(null=True, blank=True)

    class Meta:
        ordering = ["-created_at"]
        constraints = [models.CheckConstraint(condition=~Q(source_business=models.F("destination_business")), name="transfer_businesses_differ")]


class StockTransferLine(models.Model):
    transfer = models.ForeignKey(StockTransfer, on_delete=models.CASCADE, related_name="lines")
    source_product = models.ForeignKey(Product, on_delete=models.PROTECT, related_name="transfer_lines_sent")
    destination_product = models.ForeignKey(Product, on_delete=models.PROTECT, related_name="transfer_lines_received")
    quantity = models.DecimalField(max_digits=14, decimal_places=3, validators=[MinValueValidator(Decimal("0.001"))])
    unit_cost_snapshot = models.DecimalField(max_digits=14, decimal_places=4, default=0)

    class Meta:
        constraints = [models.CheckConstraint(condition=Q(quantity__gt=0), name="transfer_line_quantity_positive")]


class PurchaseOrder(models.Model):
    class Status(models.TextChoices):
        DRAFT = "draft", "Brouillon"
        ORDERED = "ordered", "Commandée"
        RECEIVED = "received", "Réceptionnée"
        CANCELLED = "cancelled", "Annulée"

    business = models.ForeignKey(Business, on_delete=models.CASCADE, related_name="purchase_orders")
    supplier = models.ForeignKey(Supplier, on_delete=models.PROTECT, related_name="purchase_orders")
    status = models.CharField(max_length=12, choices=Status.choices, default=Status.DRAFT)
    expected_at = models.DateField(null=True, blank=True)
    created_by = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.SET_NULL, null=True, blank=True, related_name="purchase_orders_created")
    created_at = models.DateTimeField(auto_now_add=True)
    ordered_at = models.DateTimeField(null=True, blank=True)
    received_at = models.DateTimeField(null=True, blank=True)

    class Meta:
        ordering = ["-created_at"]


class PurchaseOrderLine(models.Model):
    order = models.ForeignKey(PurchaseOrder, on_delete=models.CASCADE, related_name="lines")
    product = models.ForeignKey(Product, on_delete=models.PROTECT, related_name="purchase_order_lines")
    packages = models.PositiveIntegerField()
    units_per_package = models.DecimalField(max_digits=12, decimal_places=3)
    purchase_price = models.DecimalField(max_digits=14, decimal_places=2)

    class Meta:
        constraints = [models.CheckConstraint(condition=Q(packages__gt=0), name="purchase_order_packages_positive")]
