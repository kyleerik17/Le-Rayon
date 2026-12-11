from decimal import Decimal

from django.db import IntegrityError, transaction
from datetime import timedelta
from django.utils import timezone
from django.db.models import Count, F, Sum, Value, DecimalField, ExpressionWrapper
from django.db.models.functions import Coalesce, TruncDate
from rest_framework import permissions, status
from rest_framework.response import Response
from rest_framework.views import APIView

from businesses.models import Business, Membership
from .models import (AuditLog, Product, PurchaseOrder, PurchaseOrderLine, Supplier,
                     StockMovement, StockTransfer)
from .serializers import (MovementCreateSerializer, MovementSerializer, ProductSerializer,
                          TransferCreateSerializer, TransferSerializer, require_manager)
from .services import (InventoryError, build_reorder_radar_item, cancel_transfer,
                       create_transfer, record_movement, receive_transfer)


def accessible_business(user, business_id):
    if not str(business_id or "").isdigit():
        return None
    return Business.objects.filter(pk=business_id, is_active=True,
        memberships__user=user, memberships__is_active=True).first()


class ProductListCreateView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def get(self, request):
        business_id = request.query_params.get("business_id")
        if not business_id or not accessible_business(request.user, business_id):
            return Response({"detail": "Entreprise inaccessible."}, status=403)
        products = Product.objects.filter(business_id=business_id, is_active=True).annotate(
            stock=Coalesce(Sum("movements__quantity_delta"), Value(Decimal("0")), output_field=DecimalField())
        )
        query = request.query_params.get("q", "").strip()[:100]
        if query:
            products = products.filter(name__icontains=query) | products.filter(sku__icontains=query)
        return Response(ProductSerializer(products.distinct(), many=True,
            context={"request": request, "business_id": business_id}).data)

    def post(self, request):
        business_id = request.data.get("business_id")
        if not str(business_id or "").isdigit() or not require_manager(request, business_id):
            return Response({"detail": "Droits de gestion requis."}, status=403)
        serializer = ProductSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        try:
            with transaction.atomic():
                product = serializer.save(business_id=business_id)
                AuditLog.objects.create(business_id=business_id, actor=request.user, action="product.created",
                    object_type="Product", object_id=str(product.pk), description=f"Produit créé : {product.name}")
        except IntegrityError:
            return Response({"detail": "Ce code produit existe déjà dans cette entreprise."}, status=400)
        return Response(ProductSerializer(product,
            context={"request": request, "business_id": business_id}).data, status=status.HTTP_201_CREATED)


class ProductDetailView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def patch(self, request, product_id):
        product = Product.objects.filter(pk=product_id).first()
        if not product or not require_manager(request, product.business_id):
            return Response({"detail": "Produit introuvable ou droits insuffisants."}, status=404)
        unit_fields = {"purchase_unit", "base_unit", "units_per_purchase"}
        pending_transfer_lines = product.transfer_lines_received.filter(transfer__status=StockTransfer.Status.IN_TRANSIT).exists()
        if unit_fields.intersection(request.data) and (product.movements.exists() or pending_transfer_lines):
            return Response({"detail": "Les unités sont verrouillées dès le premier mouvement pour préserver l’historique."}, status=400)
        serializer = ProductSerializer(product, data=request.data, partial=True,
            context={"request": request, "business_id": product.business_id})
        serializer.is_valid(raise_exception=True)
        product = serializer.save()
        AuditLog.objects.create(business=product.business, actor=request.user, action="product.updated",
            object_type="Product", object_id=str(product.pk), description=f"Produit modifié : {product.name}")
        return Response(serializer.data)


class MovementListCreateView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def get(self, request):
        business_id = request.query_params.get("business_id")
        if not business_id or not accessible_business(request.user, business_id):
            return Response({"detail": "Entreprise inaccessible."}, status=403)
        rows = StockMovement.objects.filter(business_id=business_id).select_related("product", "created_by")[:200]
        kind = request.query_params.get("type")
        if kind in StockMovement.Type.values:
            rows = rows.filter(movement_type=kind)
        product_id = request.query_params.get("product_id")
        if product_id and product_id.isdigit():
            rows = rows.filter(product_id=product_id)
        return Response(MovementSerializer(rows, many=True,
            context={"request": request, "business_id": business_id}).data)

    def post(self, request):
        serializer = MovementCreateSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        business_id = request.data.get("business_id")
        if not str(business_id or "").isdigit():
            return Response({"detail": "business_id est requis."}, status=400)
        data = serializer.validated_data
        if data["movement_type"] in (StockMovement.Type.TRANSFER_IN, StockMovement.Type.TRANSFER_OUT):
            return Response({"detail": "Les mouvements de transfert se font depuis la page Transferts."}, status=400)
        membership = Membership.objects.filter(user=request.user, business_id=business_id,
            is_active=True, business__is_active=True).first()
        if not membership:
            return Response({"detail": "Entreprise inaccessible."}, status=403)
        manager_roles = {Membership.Role.OWNER, Membership.Role.MANAGER, Membership.Role.STOCK}
        if data["movement_type"] == StockMovement.Type.SALE:
            allowed = manager_roles | {Membership.Role.CASHIER}
        else:
            allowed = manager_roles
        if membership.role not in allowed:
            return Response({"detail": "Votre rôle ne permet pas ce mouvement."}, status=403)
        try:
            movement, created = record_movement(user=request.user, business_id=business_id, **data)
        except InventoryError as exc:
            return Response({"detail": str(exc)}, status=400)
        return Response({**MovementSerializer(movement,
            context={"request": request, "business_id": business_id}).data, "created": created},
                        status=201 if created else 200)


class DashboardView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def get(self, request):
        business_id = request.query_params.get("business_id")
        business = accessible_business(request.user, business_id) if business_id else None
        if not business:
            return Response({"detail": "Entreprise inaccessible."}, status=403)
        products = list(Product.objects.filter(business=business, is_active=True).select_related("business", "supplier").annotate(
            stock=Coalesce(Sum("movements__quantity_delta"), Value(Decimal("0")), output_field=DecimalField())
        ))
        low = [p for p in products if p.stock <= p.reorder_level]
        value = sum((p.stock * p.purchase_price / p.units_per_purchase for p in products), Decimal("0"))
        recent = StockMovement.objects.filter(business=business).select_related("product")[:8]
        now = timezone.now()
        sales = StockMovement.objects.filter(business=business,
            movement_type=StockMovement.Type.SALE,
            created_at__gte=now - timedelta(days=30))
        revenue = sales.aggregate(total=Sum(ExpressionWrapper(
            -F("quantity_delta") * F("unit_price"), output_field=DecimalField(max_digits=20, decimal_places=2)
        )))['total'] or Decimal("0")
        gross_profit = sales.aggregate(total=Sum(ExpressionWrapper(
            -F("quantity_delta") * (F("unit_price") - F("unit_cost")),
            output_field=DecimalField(max_digits=20, decimal_places=2)
        )))['total'] or Decimal("0")
        daily_sales = {}
        for row in sales.annotate(sale_day=TruncDate("created_at")).values("product_id", "sale_day").annotate(
            quantity=Sum("quantity_delta"), events=Count("id")
        ):
            daily_sales.setdefault(row["product_id"], {})[row["sale_day"]] = (row["quantity"], row["events"])
        today = timezone.localdate(now)
        previous_week_start = today - timedelta(days=13)
        weekly_revenue_by_day = {
            row["sale_day"]: row["revenue"] or Decimal("0")
            for row in sales.filter(
                created_at__date__gte=previous_week_start,
                created_at__date__lte=today,
            )
            .annotate(sale_day=TruncDate("created_at"))
            .values("sale_day")
            .annotate(
                revenue=Sum(
                    ExpressionWrapper(
                        -F("quantity_delta") * F("unit_price"),
                        output_field=DecimalField(max_digits=20, decimal_places=2),
                    )
                )
            )
        }
        last_seven_days = [
            weekly_revenue_by_day.get(today - timedelta(days=6 - index), Decimal("0"))
            for index in range(7)
        ]
        previous_seven_days = [
            weekly_revenue_by_day.get(today - timedelta(days=13 - index), Decimal("0"))
            for index in range(7)
        ]
        previous_week_revenue = sum(previous_seven_days, Decimal("0"))
        current_week_revenue = sum(last_seven_days, Decimal("0"))
        revenue_trend = (
            ((current_week_revenue - previous_week_revenue) / previous_week_revenue) * 100
            if previous_week_revenue > 0
            else None
        )
        radar = [item for product in products if (item := build_reorder_radar_item(
            product, daily_sales.get(product.pk, {}), today
        )) is not None]
        radar.sort(key=lambda item: (
            item["stockout_in_days"] is None,
            item["stockout_in_days"] if item["stockout_in_days"] is not None else 10**6,
            item["product_name"].casefold(),
        ))
        payload = {
            "business": {"id": business.pk, "name": business.name, "currency": business.currency},
            "product_count": len(products), "low_stock_count": len(low),
            "stock_value_estimate": str(value.quantize(Decimal("0.01"))),
            "sales_revenue_30d": str(revenue.quantize(Decimal("0.01"))),
            "gross_profit_estimate_30d": str(gross_profit.quantize(Decimal("0.01"))),
            "sales_last_7_days": [str(amount.quantize(Decimal("0.01"))) for amount in last_seven_days],
            "sales_previous_7_days": str(previous_week_revenue.quantize(Decimal("0.01"))),
            "sales_trend_percent_7d": (
                str(revenue_trend.quantize(Decimal("0.01")))
                if revenue_trend is not None else None
            ),
            "low_stock": ProductSerializer(low, many=True,
                context={"request": request, "business_id": business.pk}).data,
            "reorder_radar": radar,
            "recent_movements": MovementSerializer(recent, many=True,
                context={"request": request, "business_id": business.pk}).data,
        }
        if Membership.objects.filter(user=request.user, business=business,
                is_active=True, role=Membership.Role.CASHIER).exists():
            for key in ("stock_value_estimate", "sales_revenue_30d", "gross_profit_estimate_30d",
                        "sales_last_7_days", "sales_previous_7_days", "sales_trend_percent_7d"):
                payload.pop(key, None)
            for item in payload["reorder_radar"]:
                for key in ("recommended_amount", "currency", "supplier_id", "supplier_name",
                            "supplier_lead_time_days"):
                    item.pop(key, None)
        return Response(payload)


class SupplierListCreateView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def get(self, request):
        business_id = request.query_params.get("business_id")
        if not business_id or not accessible_business(request.user, business_id):
            return Response({"detail": "Entreprise inaccessible."}, status=403)
        if not require_manager(request, business_id):
            return Response({"detail": "Droits de gestion requis."}, status=403)
        return Response([self.serialize(row) for row in Supplier.objects.filter(business_id=business_id, is_active=True)])

    def post(self, request):
        business_id = request.data.get("business_id")
        if not str(business_id or "").isdigit() or not require_manager(request, business_id):
            return Response({"detail": "Droits de gestion requis."}, status=403)
        name = str(request.data.get("name", "")).strip()[:160]
        if not name:
            return Response({"name": "Le nom du fournisseur est requis."}, status=400)
        try:
            lead = int(request.data.get("lead_time_days", 0))
            if not 0 <= lead <= 365:
                raise ValueError
        except (TypeError, ValueError):
            return Response({"lead_time_days": "Saisis un délai entre 0 et 365 jours."}, status=400)
        supplier, created = Supplier.objects.get_or_create(
            business_id=business_id, name=name,
            defaults={"phone": str(request.data.get("phone", ""))[:40],
                      "email": str(request.data.get("email", ""))[:254], "lead_time_days": lead},
        )
        if not created:
            return Response({"name": "Ce fournisseur existe déjà."}, status=400)
        return Response(self.serialize(supplier), status=201)

    @staticmethod
    def serialize(row):
        return {"id": row.pk, "name": row.name, "phone": row.phone,
                "email": row.email, "lead_time_days": row.lead_time_days}


class PurchaseOrderListCreateView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    @staticmethod
    def serialize(order):
        lines = order.lines.select_related("product")
        return {
            "id": order.pk, "supplier_id": order.supplier_id, "supplier_name": order.supplier.name,
            "status": order.status, "expected_at": order.expected_at,
            "created_at": order.created_at, "ordered_at": order.ordered_at, "received_at": order.received_at,
            "total": str(sum((line.packages * line.purchase_price for line in lines), Decimal("0"))),
            "lines": [{"product_id": line.product_id, "product_name": line.product.name,
                       "packages": line.packages, "purchase_unit": line.product.purchase_unit,
                       "quantity": str(line.packages * line.units_per_package),
                       "base_unit": line.product.base_unit,
                       "line_total": str(line.packages * line.purchase_price)} for line in lines],
        }

    def get(self, request):
        business_id = request.query_params.get("business_id")
        if not business_id or not accessible_business(request.user, business_id):
            return Response({"detail": "Entreprise inaccessible."}, status=403)
        if not require_manager(request, business_id):
            return Response({"detail": "Droits de gestion requis."}, status=403)
        orders = PurchaseOrder.objects.filter(business_id=business_id).select_related("supplier").prefetch_related("lines__product")[:100]
        return Response([self.serialize(order) for order in orders])

    def post(self, request):
        business_id = request.data.get("business_id")
        if not str(business_id or "").isdigit() or not require_manager(request, business_id):
            return Response({"detail": "Droits de gestion requis."}, status=403)
        try:
            supplier = Supplier.objects.get(pk=request.data.get("supplier_id"), business_id=business_id, is_active=True)
        except (Supplier.DoesNotExist, ValueError, TypeError):
            return Response({"supplier_id": "Fournisseur introuvable pour cette boutique."}, status=400)
        values = request.data.get("lines")
        if not isinstance(values, list) or not values:
            return Response({"lines": "Ajoute au moins un produit."}, status=400)
        parsed = []
        for value in values:
            try:
                product = Product.objects.get(pk=value["product_id"], business_id=business_id, is_active=True)
                packages = int(value["packages"])
                if not 0 < packages <= 1_000_000:
                    raise ValueError
            except (KeyError, Product.DoesNotExist, ValueError, TypeError):
                return Response({"lines": "Produit ou quantité de colis invalide."}, status=400)
            parsed.append((product, packages))
        order = PurchaseOrder.objects.create(
            business_id=business_id, supplier=supplier, created_by=request.user,
            expected_at=timezone.localdate() + timedelta(days=supplier.lead_time_days),
        )
        PurchaseOrderLine.objects.bulk_create([
            PurchaseOrderLine(order=order, product=product, packages=packages,
                              units_per_package=product.units_per_purchase, purchase_price=product.purchase_price)
            for product, packages in parsed
        ])
        AuditLog.objects.create(business_id=business_id, actor=request.user, action="purchase_order.draft",
            object_type="PurchaseOrder", object_id=str(order.pk), description=f"Brouillon de commande #{order.pk} créé")
        return Response(self.serialize(order), status=201)


class PurchaseOrderActionView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def post(self, request, order_id, action):
        with transaction.atomic():
            order = PurchaseOrder.objects.select_for_update().select_related("supplier").filter(pk=order_id).first()
            if not order or not require_manager(request, order.business_id):
                return Response({"detail": "Commande introuvable ou droits insuffisants."}, status=404)
            if action == "order":
                if order.status != PurchaseOrder.Status.DRAFT:
                    return Response({"detail": "Seul un brouillon peut être marqué comme envoyé."}, status=400)
                order.status = PurchaseOrder.Status.ORDERED
                order.ordered_at = timezone.now()
                order.save(update_fields=["status", "ordered_at"])
            elif action == "receive":
                if order.status != PurchaseOrder.Status.ORDERED:
                    return Response({"detail": "Seule une commande envoyée peut être réceptionnée."}, status=400)
                for line in order.lines.select_related("product"):
                    StockMovement.objects.create(
                        business=order.business, product=line.product, movement_type=StockMovement.Type.IN,
                        quantity_delta=line.packages * line.units_per_package,
                        unit_cost=line.purchase_price / line.units_per_package,
                        note=f"Réception commande #{order.pk}", created_by=request.user,
                    )
                order.status = PurchaseOrder.Status.RECEIVED
                order.received_at = timezone.now()
                order.save(update_fields=["status", "received_at"])
            else:
                return Response({"detail": "Action inconnue."}, status=404)
            AuditLog.objects.create(business=order.business, actor=request.user,
                action=f"purchase_order.{action}", object_type="PurchaseOrder", object_id=str(order.pk),
                description=f"Commande #{order.pk} : {order.get_status_display()}")
        return Response(PurchaseOrderListCreateView.serialize(order))


class TransferListCreateView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def get(self, request):
        business_id = request.query_params.get("business_id")
        if not business_id or not accessible_business(request.user, business_id):
            return Response({"detail": "Entreprise inaccessible."}, status=403)
        rows = StockTransfer.objects.filter(source_business_id=business_id) | StockTransfer.objects.filter(destination_business_id=business_id)
        return Response(TransferSerializer(rows.distinct().prefetch_related("lines").select_related("source_business", "destination_business"), many=True).data)

    def post(self, request):
        serializer = TransferCreateSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        try:
            transfer = create_transfer(user=request.user, **serializer.validated_data)
        except InventoryError as exc:
            return Response({"detail": str(exc)}, status=400)
        return Response(TransferSerializer(transfer).data, status=201)


class TransferReceiveView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def post(self, request, transfer_id):
        try:
            transfer = receive_transfer(user=request.user, transfer_id=transfer_id)
        except InventoryError as exc:
            return Response({"detail": str(exc)}, status=400)
        return Response(TransferSerializer(transfer).data)


class TransferCancelView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def post(self, request, transfer_id):
        try:
            transfer = cancel_transfer(user=request.user, transfer_id=transfer_id)
        except InventoryError as exc:
            return Response({"detail": str(exc)}, status=400)
        return Response(TransferSerializer(transfer).data)


class AuditListView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def get(self, request):
        business_id = request.query_params.get("business_id")
        if not business_id or not accessible_business(request.user, business_id):
            return Response({"detail": "Entreprise inaccessible."}, status=403)
        if not require_manager(request, business_id):
            return Response({"detail": "Droits de gestion requis."}, status=403)
        rows = AuditLog.objects.filter(business_id=business_id).select_related("actor")[:200]
        return Response([{"id": row.pk, "actor": (row.actor.get_full_name() or row.actor.email) if row.actor else "Compte supprimé",
            "action": row.action, "description": row.description, "created_at": row.created_at}
            for row in rows])
