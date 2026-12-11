from django.contrib import admin
from .models import (AuditLog, Product, PurchaseOrder, PurchaseOrderLine,
                     StockMovement, StockTransfer, StockTransferLine, Supplier)


@admin.register(Supplier)
class SupplierAdmin(admin.ModelAdmin):
    list_display = ("name", "business", "phone", "email", "lead_time_days", "is_active")
    list_filter = ("business", "is_active")
    search_fields = ("name", "email", "phone", "business__name")


class PurchaseOrderLineInline(admin.TabularInline):
    model = PurchaseOrderLine
    extra = 0
    can_delete = False
    readonly_fields = ("product", "packages", "units_per_package", "purchase_price")

    def has_add_permission(self, request, obj=None):
        return False


@admin.register(PurchaseOrder)
class PurchaseOrderAdmin(admin.ModelAdmin):
    list_display = ("id", "business", "supplier", "status", "expected_at", "created_at", "received_at")
    list_filter = ("business", "status", "created_at")
    search_fields = ("supplier__name", "business__name", "id")
    readonly_fields = ("business", "supplier", "status", "expected_at", "created_by",
                       "created_at", "ordered_at", "received_at")
    inlines = (PurchaseOrderLineInline,)

    def has_add_permission(self, request):
        return False

    def has_delete_permission(self, request, obj=None):
        return False

class TransferLineInline(admin.TabularInline):
    model = StockTransferLine
    extra = 0
    can_delete = False
    readonly_fields = ("source_product", "destination_product", "quantity", "unit_cost_snapshot")

    def has_add_permission(self, request, obj=None):
        return False

@admin.register(Product)
class ProductAdmin(admin.ModelAdmin):
    list_display = ("name", "business", "sku", "purchase_price", "sale_price", "reorder_level", "is_active")
    list_filter = ("business", "is_active", "category")
    search_fields = ("name", "sku", "business__name")

    def get_readonly_fields(self, request, obj=None):
        fields = ["business"] if obj else []
        if obj and (obj.movements.exists() or obj.transfer_lines_received.filter(transfer__status="in_transit").exists()):
            fields.extend(["purchase_unit", "base_unit", "units_per_purchase"])
        return fields

@admin.register(StockMovement)
class StockMovementAdmin(admin.ModelAdmin):
    list_display = ("product", "business", "movement_type", "quantity_delta", "created_by", "created_at")
    list_filter = ("business", "movement_type", "created_at")
    search_fields = ("product__name", "note", "created_by__email")
    readonly_fields = ("business", "product", "movement_type", "quantity_delta", "unit_cost", "unit_price", "note", "client_id", "created_by", "created_at")

    def has_add_permission(self, request):
        return False

    def has_change_permission(self, request, obj=None):
        return False

    def has_delete_permission(self, request, obj=None):
        return False

@admin.register(StockTransfer)
class StockTransferAdmin(admin.ModelAdmin):
    list_display = ("id", "source_business", "destination_business", "status", "created_at", "received_at")
    list_filter = ("status", "created_at")
    inlines = [TransferLineInline]

    def has_add_permission(self, request):
        return False

    def has_change_permission(self, request, obj=None):
        return False

    def has_delete_permission(self, request, obj=None):
        return False

@admin.register(AuditLog)
class AuditLogAdmin(admin.ModelAdmin):
    list_display = ("business", "actor", "action", "object_type", "object_id", "created_at")
    list_filter = ("business", "action", "created_at")
    search_fields = ("actor__email", "description", "object_id")
    readonly_fields = ("business", "actor", "action", "object_type", "object_id", "description", "created_at")

    def has_add_permission(self, request):
        return False

    def has_change_permission(self, request, obj=None):
        return False

    def has_delete_permission(self, request, obj=None):
        return False
