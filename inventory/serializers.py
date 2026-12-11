from decimal import Decimal

from rest_framework import serializers

from businesses.models import Membership
from .models import Product, StockMovement, StockTransfer, StockTransferLine


class ProductSerializer(serializers.ModelSerializer):
    stock = serializers.SerializerMethodField()
    class Meta:
        model = Product
        fields = ["id", "name", "sku", "category", "purchase_unit", "base_unit",
                  "units_per_purchase", "purchase_price", "sale_price", "reorder_level",
                  "is_active", "stock", "created_at", "updated_at"]
        read_only_fields = ["id", "created_at", "updated_at"]

    def get_fields(self):
        fields = super().get_fields()
        request = self.context.get("request")
        business_id = self.context.get("business_id")
        if business_id is None and self.instance is not None and hasattr(self.instance, "business_id"):
            business_id = self.instance.business_id
        if request is not None and business_id and Membership.objects.filter(
            user=request.user, business_id=business_id, is_active=True,
            role=Membership.Role.CASHIER,
        ).exists():
            fields.pop("purchase_price", None)
        return fields

    def get_stock(self, product):
        from .services import stock_for
        return product.stock if hasattr(product, "stock") else stock_for(product)

    def validate(self, attrs):
        supplier = attrs.get("supplier", getattr(self.instance, "supplier", None))
        business_id = self.initial_data.get("business_id") if hasattr(self, "initial_data") else None
        if self.instance is not None:
            business_id = self.instance.business_id
        if supplier is not None and str(supplier.business_id) != str(business_id):
            raise serializers.ValidationError({"supplier": "Le fournisseur doit appartenir à la même boutique."})
        if attrs.get("units_per_purchase", 1) <= 0:
            raise serializers.ValidationError({"units_per_purchase": "Le facteur doit être positif."})
        if attrs.get("purchase_price", 0) < 0 or attrs.get("sale_price", 0) < 0:
            raise serializers.ValidationError("Les prix ne peuvent pas être négatifs.")
        if attrs.get("reorder_level", 0) < 0:
            raise serializers.ValidationError({"reorder_level": "Le seuil ne peut pas être négatif."})
        return attrs


class MovementSerializer(serializers.ModelSerializer):
    class Meta:
        model = StockMovement
        fields = ["id", "product", "movement_type", "quantity_delta", "unit_cost", "unit_price", "note", "created_at"]

    def get_fields(self):
        fields = super().get_fields()
        request = self.context.get("request")
        business_id = self.context.get("business_id")
        if business_id is None and self.instance is not None and hasattr(self.instance, "business_id"):
            business_id = self.instance.business_id
        if request is not None and business_id and Membership.objects.filter(
            user=request.user, business_id=business_id, is_active=True,
            role=Membership.Role.CASHIER,
        ).exists():
            fields.pop("unit_cost", None)
        return fields


class MovementCreateSerializer(serializers.Serializer):
    product_id = serializers.IntegerField()
    movement_type = serializers.ChoiceField(choices=StockMovement.Type.choices)
    quantity = serializers.DecimalField(max_digits=14, decimal_places=3, min_value=Decimal("0.001"))
    unit = serializers.CharField(max_length=32)
    note = serializers.CharField(max_length=240, required=False, allow_blank=True)
    client_id = serializers.UUIDField(required=False)
    adjustment_direction = serializers.ChoiceField(choices=["increase", "decrease"], required=False)


class TransferLineInputSerializer(serializers.Serializer):
    source_product_id = serializers.IntegerField()
    destination_product_id = serializers.IntegerField()
    quantity = serializers.DecimalField(max_digits=14, decimal_places=3, min_value=Decimal("0.001"))


class TransferCreateSerializer(serializers.Serializer):
    source_business_id = serializers.IntegerField()
    destination_business_id = serializers.IntegerField()
    note = serializers.CharField(max_length=240, required=False, allow_blank=True)
    lines = TransferLineInputSerializer(many=True)


class TransferLineSerializer(serializers.ModelSerializer):
    source_product_name = serializers.CharField(source="source_product.name", read_only=True)
    destination_product_name = serializers.CharField(source="destination_product.name", read_only=True)
    class Meta:
        model = StockTransferLine
        fields = ["source_product_name", "destination_product_name", "quantity"]


class TransferSerializer(serializers.ModelSerializer):
    source_name = serializers.CharField(source="source_business.name", read_only=True)
    destination_name = serializers.CharField(source="destination_business.name", read_only=True)
    lines = TransferLineSerializer(many=True, read_only=True)
    class Meta:
        model = StockTransfer
        fields = ["id", "source_business", "destination_business", "source_name", "destination_name",
                  "status", "note", "created_at", "received_at", "cancelled_at", "lines"]


def require_manager(request, business_id):
    allowed = {Membership.Role.OWNER, Membership.Role.MANAGER, Membership.Role.STOCK}
    return Membership.objects.filter(user=request.user, business_id=business_id,
                                     is_active=True, business__is_active=True,
                                     role__in=allowed).exists()
