from datetime import date, timedelta
from decimal import Decimal, ROUND_CEILING

from django.db import IntegrityError, transaction
from django.db.models import Sum

from businesses.models import Membership
from .models import AuditLog, Product, StockMovement, StockTransfer, StockTransferLine


class InventoryError(Exception):
    """A business rule rejected a stock operation."""


def membership_for(user, business_id, roles=None):
    membership = Membership.objects.filter(
        user=user, business_id=business_id, is_active=True, business__is_active=True
    ).select_related("business").first()
    if membership is None or (roles and membership.role not in roles):
        raise InventoryError("Accès refusé pour cette entreprise.")
    return membership


def stock_for(product):
    return (product.movements.aggregate(total=Sum("quantity_delta"))["total"] or Decimal("0"))


def build_reorder_radar_item(product, sales_by_day, today: date):
    """Build an explainable 14-day reorder signal from daily base-unit sales.

    ``sales_by_day`` maps dates to ``(signed_quantity, event_count)``. Sales are
    stored as negative movements, so quantities are normalized to positive.
    A forecast is withheld until there are at least five sales across three
    separate days; threshold-based guidance remains available meanwhile.
    """
    recent_start = today - timedelta(days=13)
    previous_start = today - timedelta(days=29)
    previous_end = today - timedelta(days=14)

    totals = {day: (abs(Decimal(str(values[0]))), int(values[1]))
              for day, values in sales_by_day.items()}
    units_30d = sum((units for units, _ in totals.values()), Decimal("0"))
    event_count = sum(events for _, events in totals.values())
    active_days = sum(1 for units, _ in totals.values() if units > 0)
    has_history = event_count >= 5 and active_days >= 3

    recent_units = sum((units for day, (units, _) in totals.items()
                        if recent_start <= day <= today), Decimal("0"))
    previous_units = sum((units for day, (units, _) in totals.items()
                          if previous_start <= day <= previous_end), Decimal("0"))
    average_30d = units_30d / Decimal("30")
    recent_daily = recent_units / Decimal("14")
    previous_daily = previous_units / Decimal("16")

    if has_history:
        # Give recent demand more weight while retaining the full month as a stabilizer.
        forecast_daily = (recent_daily * Decimal("0.6") + average_30d * Decimal("0.4"))
        if previous_daily > 0 and recent_daily >= previous_daily * Decimal("1.2"):
            trend = "increasing"
        elif previous_daily > 0 and recent_daily <= previous_daily * Decimal("0.8"):
            trend = "decreasing"
        elif previous_daily == 0 and recent_daily > 0:
            trend = "new_activity"
        else:
            trend = "stable"
        confidence = "high" if event_count >= 8 and active_days >= 5 else "medium"
        stockout_days = (
            max(int((product.stock / forecast_daily).to_integral_value(rounding=ROUND_CEILING)), 0)
            if forecast_daily > 0 else None
        )
    else:
        forecast_daily = None
        trend = "unknown"
        confidence = "insufficient"
        stockout_days = None

    supplier = getattr(product, "supplier", None)
    lead_days = supplier.lead_time_days if supplier else 0
    target_days = max(14, lead_days + 7)
    is_below_threshold = product.stock <= product.reorder_level
    needs_attention = is_below_threshold or (
        stockout_days is not None and stockout_days <= target_days
    )
    if not needs_attention:
        return None

    target_stock = max(
        product.reorder_level * 2,
        (forecast_daily or Decimal("0")) * Decimal(target_days),
        Decimal("1"),
    )
    missing = max(target_stock - product.stock, Decimal("0"))
    package_factor = product.units_per_purchase
    packages = int((missing / package_factor).to_integral_value(rounding=ROUND_CEILING))
    order_quantity = (Decimal(packages) * package_factor).quantize(Decimal("0.001"))
    order_amount = Decimal(packages) * product.purchase_price

    if stockout_days == 0:
        reason = "Stock épuisé selon le solde enregistré ; vérifie le comptage avant commande."
    elif confidence == "insufficient":
        reason = "Historique trop court : proposition basée sur le seuil de stock défini."
    elif trend == "increasing":
        reason = "Les ventes récentes accélèrent ; la projection donne plus de poids aux 14 derniers jours."
    elif trend == "decreasing":
        reason = "Les ventes ralentissent ; la projection combine les 14 derniers jours et le mois écoulé."
    else:
        reason = "Projection calculée à partir des ventes des 30 derniers jours."
    if lead_days > 0:
        reason += f" Délai fournisseur enregistré : {lead_days} jours."

    return {
        "product_id": product.pk,
        "product_name": product.name,
        "stock": str(product.stock),
        "base_unit": product.base_unit,
        "purchase_unit": product.purchase_unit,
        "units_per_purchase": str(package_factor),
        "reorder_level": str(product.reorder_level),
        "estimated_daily_sales": str(forecast_daily) if forecast_daily is not None else None,
        "stockout_in_days": stockout_days,
        "trend": trend,
        "confidence": confidence,
        "reason": reason,
        "recommended_packages": packages,
        "recommended_quantity": str(order_quantity),
        "recommended_amount": str(order_amount.quantize(Decimal("0.01"))),
        "currency": product.business.currency,
        "supplier_id": supplier.pk if supplier else None,
        "supplier_name": supplier.name if supplier else None,
        "supplier_lead_time_days": lead_days,
        "window_days": 30,
        "target_days": target_days,
    }


@transaction.atomic
def record_movement(*, user, business_id, product_id, movement_type, quantity, unit,
                    note="", client_id=None, adjustment_direction=None):
    membership = membership_for(user, business_id)
    if movement_type not in StockMovement.Type.values:
        raise InventoryError("Type de mouvement invalide.")
    privileged = {Membership.Role.OWNER, Membership.Role.MANAGER, Membership.Role.STOCK}
    allowed = privileged | ({Membership.Role.CASHIER} if movement_type == StockMovement.Type.SALE else set())
    if membership.role not in allowed:
        raise InventoryError("Votre rôle ne permet pas ce mouvement.")
    quantity = Decimal(str(quantity))
    if quantity <= 0:
        raise InventoryError("La quantité doit être supérieure à zéro.")
    product = Product.objects.select_for_update().filter(
        business_id=business_id, pk=product_id, is_active=True
    ).first()
    if product is None:
        raise InventoryError("Produit introuvable dans cette entreprise.")
    if unit == product.purchase_unit:
        quantity_base = quantity * product.units_per_purchase
    elif unit == product.base_unit:
        quantity_base = quantity
    else:
        raise InventoryError("Unité inconnue pour ce produit.")

    if movement_type == StockMovement.Type.IN:
        delta = quantity_base
        unit_cost = product.purchase_price / product.units_per_purchase
        unit_price = Decimal("0")
    elif movement_type in (StockMovement.Type.SALE, StockMovement.Type.LOSS, StockMovement.Type.TRANSFER_OUT):
        delta = -quantity_base
        unit_cost = product.purchase_price / product.units_per_purchase
        unit_price = product.sale_price if movement_type == StockMovement.Type.SALE else Decimal("0")
    elif movement_type == StockMovement.Type.ADJUSTMENT:
        if adjustment_direction not in ("increase", "decrease"):
            raise InventoryError("Précise si l’ajustement ajoute ou retire du stock.")
        delta = quantity_base if adjustment_direction == "increase" else -quantity_base
        unit_cost = product.purchase_price / product.units_per_purchase
        unit_price = Decimal("0")
    else:
        raise InventoryError("Les entrées de transfert sont générées à la réception.")
    delta = delta.quantize(Decimal("0.001"))
    if delta == 0:
        raise InventoryError("La quantité est trop petite pour être enregistrée.")

    if client_id:
        existing = StockMovement.objects.filter(business_id=business_id, client_id=client_id).first()
        if existing:
            same_request = (existing.product_id == product.pk
                            and existing.movement_type == movement_type
                            and existing.quantity_delta == delta
                            and existing.note == note.strip()[:240])
            if not same_request:
                raise InventoryError("Cette référence a déjà servi pour un autre mouvement.")
            return existing, False

    current = stock_for(product)
    if current + delta < 0:
        raise InventoryError(f"Stock insuffisant : {current} {product.base_unit} disponible(s).")
    try:
        with transaction.atomic():
            movement = StockMovement.objects.create(
                business_id=business_id, product=product, movement_type=movement_type,
                quantity_delta=delta, unit_cost=unit_cost, unit_price=unit_price, note=note.strip()[:240],
                client_id=client_id, created_by=user,
            )
    except IntegrityError:
        if client_id:
            existing = StockMovement.objects.filter(business_id=business_id, client_id=client_id).first()
            if existing and existing.product_id == product.pk and existing.movement_type == movement_type and existing.quantity_delta == delta and existing.note == note.strip()[:240]:
                return existing, False
            if existing:
                raise InventoryError("Cette référence a déjà servi pour un autre mouvement.")
        raise
    AuditLog.objects.create(
        business_id=business_id, actor=user, action=f"stock.{movement_type}",
        object_type="StockMovement", object_id=str(movement.pk),
        description=f"{product.name} : {delta:+} {product.base_unit}",
    )
    return movement, True


@transaction.atomic
def create_transfer(*, user, source_business_id, destination_business_id, lines, note=""):
    membership_for(user, source_business_id, {Membership.Role.OWNER, Membership.Role.MANAGER, Membership.Role.STOCK})
    membership_for(user, destination_business_id, {Membership.Role.OWNER, Membership.Role.MANAGER, Membership.Role.STOCK})
    if str(source_business_id) == str(destination_business_id):
        raise InventoryError("Choisis deux entreprises différentes.")
    if not lines:
        raise InventoryError("Ajoute au moins un produit au transfert.")
    source_ids = [int(item["source_product_id"]) for item in lines]
    if len(source_ids) != len(set(source_ids)):
        raise InventoryError("Chaque produit doit apparaître une seule fois dans un transfert.")
    transfer = StockTransfer.objects.create(
        source_business_id=source_business_id, destination_business_id=destination_business_id,
        created_by=user, note=note.strip()[:240],
    )
    for item in lines:
        source = Product.objects.select_for_update().filter(
            pk=item["source_product_id"], business_id=source_business_id, is_active=True
        ).first()
        destination = Product.objects.filter(
            pk=item["destination_product_id"], business_id=destination_business_id, is_active=True
        ).first()
        quantity = Decimal(str(item["quantity"]))
        if not source or not destination:
            raise InventoryError("Un produit ne correspond pas à l’entreprise de départ ou d’arrivée.")
        if source.base_unit != destination.base_unit or quantity <= 0:
            raise InventoryError("Les unités doivent correspondre et la quantité être positive.")
        if stock_for(source) < quantity:
            raise InventoryError(f"Stock insuffisant pour {source.name}.")
        StockTransferLine.objects.create(
            transfer=transfer, source_product=source, destination_product=destination,
            quantity=quantity, unit_cost_snapshot=source.purchase_price / source.units_per_purchase,
        )
        StockMovement.objects.create(
            business_id=source_business_id, product=source,
            movement_type=StockMovement.Type.TRANSFER_OUT, quantity_delta=-quantity,
            unit_cost=source.purchase_price / source.units_per_purchase,
            note=f"Transfert #{transfer.pk}", created_by=user,
        )
    AuditLog.objects.create(
        business_id=source_business_id, actor=user, action="transfer.created",
        object_type="StockTransfer", object_id=str(transfer.pk),
        description=f"Transfert vers {transfer.destination_business.name}",
    )
    return transfer


@transaction.atomic
def receive_transfer(*, user, transfer_id):
    transfer = StockTransfer.objects.select_for_update().select_related(
        "source_business", "destination_business"
    ).filter(pk=transfer_id).first()
    if transfer is None:
        raise InventoryError("Transfert introuvable.")
    membership_for(user, transfer.destination_business_id,
                   {Membership.Role.OWNER, Membership.Role.MANAGER, Membership.Role.STOCK})
    if transfer.status != StockTransfer.Status.IN_TRANSIT:
        raise InventoryError("Ce transfert n’est plus en attente de réception.")
    for line in transfer.lines.select_related("source_product", "destination_product"):
        StockMovement.objects.create(
            business_id=transfer.destination_business_id, product=line.destination_product,
            movement_type=StockMovement.Type.TRANSFER_IN, quantity_delta=line.quantity,
            unit_cost=line.unit_cost_snapshot,
            note=f"Réception du transfert #{transfer.pk}", created_by=user,
        )
    transfer.status = StockTransfer.Status.RECEIVED
    transfer.received_by = user
    from django.utils import timezone
    transfer.received_at = timezone.now()
    transfer.save(update_fields=["status", "received_by", "received_at"])
    AuditLog.objects.create(
        business=transfer.destination_business, actor=user, action="transfer.received",
        object_type="StockTransfer", object_id=str(transfer.pk),
        description=f"Réception depuis {transfer.source_business.name}",
    )
    return transfer


@transaction.atomic
def cancel_transfer(*, user, transfer_id):
    transfer = StockTransfer.objects.select_for_update().select_related(
        "source_business", "destination_business"
    ).filter(pk=transfer_id).first()
    if transfer is None:
        raise InventoryError("Transfert introuvable.")
    membership_for(user, transfer.source_business_id,
                   {Membership.Role.OWNER, Membership.Role.MANAGER, Membership.Role.STOCK})
    if transfer.status != StockTransfer.Status.IN_TRANSIT:
        raise InventoryError("Seul un transfert en transit peut être annulé.")
    for line in transfer.lines.select_related("source_product"):
        source = Product.objects.select_for_update().get(pk=line.source_product_id)
        StockMovement.objects.create(
            business_id=transfer.source_business_id, product=source,
            movement_type=StockMovement.Type.TRANSFER_RETURN, quantity_delta=line.quantity,
            unit_cost=line.unit_cost_snapshot,
            note=f"Annulation du transfert #{transfer.pk}", created_by=user,
        )
    from django.utils import timezone
    transfer.status = StockTransfer.Status.CANCELLED
    transfer.cancelled_by = user
    transfer.cancelled_at = timezone.now()
    transfer.save(update_fields=["status", "cancelled_by", "cancelled_at"])
    AuditLog.objects.create(
        business=transfer.source_business, actor=user, action="transfer.cancelled",
        object_type="StockTransfer", object_id=str(transfer.pk),
        description=f"Transfert vers {transfer.destination_business.name} annulé",
    )
    return transfer
