from decimal import Decimal
from django import forms
from datetime import timedelta
from urllib.parse import quote

from django.contrib import messages
from django.contrib.auth import authenticate, login, logout
from django.contrib.auth.decorators import login_required
from django.core.cache import cache
from django.db import IntegrityError, transaction
from django.db import DataError
from django.db.models import F, Sum, DecimalField, ExpressionWrapper
from django.utils import timezone
from django.db.models.functions import Coalesce
from django.http import HttpResponseForbidden
from django.http import HttpResponse
from django.shortcuts import redirect, render
from django.views.decorators.http import require_http_methods, require_POST
from django.views.decorators.http import require_GET

from businesses.models import Business, Membership
from .models import (AuditLog, Product, PurchaseOrder, PurchaseOrderLine, StockMovement,
                     StockTransfer, Supplier)
from .services import InventoryError, cancel_transfer, create_transfer, receive_transfer, record_movement


class ProductCreateForm(forms.Form):
    name = forms.CharField(max_length=160, strip=True)
    sku = forms.CharField(max_length=64, required=False, strip=True)
    category = forms.CharField(max_length=80, required=False, strip=True)
    purchase_unit = forms.CharField(max_length=32, initial="unité", strip=True)
    base_unit = forms.CharField(max_length=32, initial="unité", strip=True)
    units_per_purchase = forms.DecimalField(max_digits=12, decimal_places=3, min_value=Decimal("0.001"))
    purchase_price = forms.DecimalField(max_digits=14, decimal_places=2, min_value=Decimal("0"))
    sale_price = forms.DecimalField(max_digits=14, decimal_places=2, min_value=Decimal("0"))
    reorder_level = forms.DecimalField(max_digits=14, decimal_places=3, min_value=Decimal("0"))


class SupplierCreateForm(forms.Form):
    name = forms.CharField(max_length=160, strip=True)
    phone = forms.CharField(max_length=40, required=False, strip=True)
    email = forms.EmailField(max_length=254, required=False)
    lead_time_days = forms.IntegerField(min_value=0, max_value=365, initial=0)


MANAGER_ROLES = {Membership.Role.OWNER, Membership.Role.MANAGER, Membership.Role.STOCK}


@require_http_methods(["GET", "POST"])
def sign_in(request):
    if request.user.is_authenticated:
        return redirect("stock-dashboard")
    error = ""
    if request.method == "POST":
        email = request.POST.get("email", "").strip().lower()
        password = request.POST.get("password", "")
        remote_ip = request.META.get("REMOTE_ADDR", "unknown")
        attempts_key = f"stockpro:login:{remote_ip}"
        cache.add(attempts_key, 0, timeout=900)
        if cache.get(attempts_key, 0) >= 30:
            return render(request, "inventory/login.html", {"error": "Trop de tentatives. Réessayez dans quelques minutes."}, status=429)
        user = authenticate(request, email=email.lower(), password=password)
        if user:
            cache.delete(attempts_key)
            login(request, user)
            return redirect("stock-dashboard")
        cache.incr(attempts_key)
        error = "Adresse e-mail ou mot de passe incorrect."
    return render(request, "inventory/login.html", {"error": error})


@require_POST
def sign_out(request):
    logout(request)
    return redirect("stock-login")


@require_GET
def offline_page(request):
    return render(request, "inventory/offline.html")


@require_GET
def service_worker(request):
    script = """
const CACHE = 'lerayon-shell-v2';
const SHELL = ['/static/inventory/app.css', '/static/inventory/app.js', '/static/inventory/manifest.webmanifest', '/offline/'];
self.addEventListener('install', event => event.waitUntil(caches.open(CACHE).then(cache => cache.addAll(SHELL)).then(() => self.skipWaiting())));
self.addEventListener('activate', event => event.waitUntil(caches.keys().then(keys => Promise.all(keys.filter(key => (key.startsWith('stockpro-') || key.startsWith('lerayon-')) && key !== CACHE).map(key => caches.delete(key)))).then(() => self.clients.claim())));
self.addEventListener('fetch', event => {
  const request = event.request;
  const url = new URL(request.url);
  if (request.method !== 'GET' || url.origin !== self.location.origin || url.pathname.startsWith('/api/') || url.pathname.startsWith('/admin/')) return;
  if (url.pathname.startsWith('/static/inventory/')) {
    event.respondWith(caches.match(request).then(cached => cached || fetch(request).then(response => { const copy = response.clone(); caches.open(CACHE).then(cache => cache.put(request, copy)); return response; })));
  } else if (request.mode === 'navigate') {
    event.respondWith(fetch(request).catch(() => caches.match('/offline/')));
  }
});
"""
    response = HttpResponse(script, content_type="application/javascript")
    response["Service-Worker-Allowed"] = "/"
    response["Cache-Control"] = "no-cache"
    return response


def chosen_business(request):
    memberships = Membership.objects.filter(user=request.user, is_active=True, business__is_active=True).select_related("business").order_by("business__name")
    requested_id = request.GET.get("business") or request.POST.get("business_id")
    selected = memberships.filter(business_id=requested_id).first() if requested_id else memberships.first()
    return memberships, selected


@login_required(login_url="stock-login")
def dashboard(request):
    memberships, membership = chosen_business(request)
    if membership is None:
        return render(request, "inventory/empty_business.html")
    business = membership.business
    products = Product.objects.filter(business=business, is_active=True).annotate(
        stock=Coalesce(Sum("movements__quantity_delta"), Decimal("0"))
    )
    low_stock = [p for p in products if p.stock <= p.reorder_level]
    stock_value = sum((p.stock * p.purchase_price / p.units_per_purchase for p in products), Decimal("0"))
    sales = StockMovement.objects.filter(business=business, movement_type=StockMovement.Type.SALE,
        created_at__gte=timezone.now() - timedelta(days=30))
    revenue = sales.aggregate(total=Sum(ExpressionWrapper(
        -F("quantity_delta") * F("unit_price"), output_field=DecimalField(max_digits=20, decimal_places=2)
    )))['total'] or Decimal("0")
    gross_profit = sales.aggregate(total=Sum(ExpressionWrapper(
        -F("quantity_delta") * (F("unit_price") - F("unit_cost")),
        output_field=DecimalField(max_digits=20, decimal_places=2)
    )))['total'] or Decimal("0")
    incoming = StockTransfer.objects.filter(destination_business=business, status=StockTransfer.Status.IN_TRANSIT).select_related("source_business").prefetch_related("lines__source_product", "lines__destination_product")
    recent = StockMovement.objects.filter(business=business).select_related("product", "created_by")[:8]
    return render(request, "inventory/dashboard.html", {
        "memberships": memberships, "membership": membership, "business": business,
        "products": products, "product_count": products.count(), "low_stock": low_stock,
        "stock_value": stock_value, "incoming": incoming, "recent": recent,
        "revenue_30d": revenue, "gross_profit_30d": gross_profit,
        "can_view_financials": membership.role != Membership.Role.CASHIER,
    })


@login_required(login_url="stock-login")
@require_http_methods(["GET", "POST"])
def product_create(request):
    memberships, membership = chosen_business(request)
    if not membership or membership.role not in {Membership.Role.OWNER, Membership.Role.MANAGER, Membership.Role.STOCK}:
        return HttpResponseForbidden("Droits de gestion requis.")
    if request.method == "POST":
        form = ProductCreateForm(request.POST)
        if form.is_valid():
            data = form.cleaned_data
            try:
                with transaction.atomic():
                    product = Product.objects.create(
                        business=membership.business, name=data["name"],
                        sku=data["sku"], category=data["category"],
                        purchase_unit=data["purchase_unit"], base_unit=data["base_unit"],
                        units_per_purchase=data["units_per_purchase"],
                        purchase_price=data["purchase_price"], sale_price=data["sale_price"],
                        reorder_level=data["reorder_level"],
                    )
                    AuditLog.objects.create(business=membership.business, actor=request.user, action="product.created",
                        object_type="Product", object_id=str(product.pk), description=f"Produit créé : {product.name}")
                messages.success(request, f"{product.name} a été ajouté à la liste.")
                return redirect(f"/produits/?business={membership.business_id}")
            except IntegrityError:
                messages.error(request, "Ce code produit existe déjà pour cette boutique.")
            except DataError:
                messages.error(request, "Une valeur dépasse la capacité autorisée. Vérifie les montants et les quantités.")
        else:
            for field_errors in form.errors.values():
                for error in field_errors:
                    messages.error(request, error)
    return render(request, "inventory/product_form.html", {"memberships": memberships, "membership": membership})


@login_required(login_url="stock-login")
@require_POST
def movement_create(request):
    memberships, membership = chosen_business(request)
    if not membership:
        return HttpResponseForbidden("Boutique inaccessible.")
    try:
        movement, created = record_movement(
            user=request.user, business_id=membership.business_id,
            product_id=request.POST.get("product_id"), movement_type=request.POST.get("movement_type"),
            quantity=request.POST.get("quantity"), unit=request.POST.get("unit"),
            note=request.POST.get("note", ""), client_id=request.POST.get("client_id") or None,
            adjustment_direction=request.POST.get("adjustment_direction") or None,
        )
        messages.success(request, "Mouvement enregistré." if created else "Ce mouvement avait déjà été synchronisé.")
    except (InventoryError, ValueError, TypeError) as exc:
        messages.error(request, str(exc) or "Vérifie la quantité et l’unité.")
    return redirect(f"/?business={membership.business_id}")


@login_required(login_url="stock-login")
def products_page(request):
    memberships, membership = chosen_business(request)
    if not membership:
        return render(request, "inventory/empty_business.html")
    products = Product.objects.filter(business=membership.business, is_active=True).annotate(
        stock=Coalesce(Sum("movements__quantity_delta"), Decimal("0"))
    )
    query = request.GET.get("q", "").strip()[:100]
    if query:
        products = products.filter(name__icontains=query) | products.filter(sku__icontains=query)
    return render(request, "inventory/products.html", {"memberships": memberships, "membership": membership, "products": products, "query": query})


@login_required(login_url="stock-login")
@require_http_methods(["GET", "POST"])
def suppliers_page(request):
    memberships, membership = chosen_business(request)
    if not membership:
        return render(request, "inventory/empty_business.html")
    if membership.role not in MANAGER_ROLES:
        return HttpResponseForbidden("Droits de gestion requis.")

    form = SupplierCreateForm(request.POST or None)
    if request.method == "POST" and form.is_valid():
        values = form.cleaned_data
        if Supplier.objects.filter(business=membership.business, name__iexact=values["name"]).exists():
            form.add_error("name", "Ce fournisseur existe déjà dans cette boutique.")
        else:
            supplier = Supplier.objects.create(business=membership.business, **values)
            AuditLog.objects.create(
                business=membership.business, actor=request.user, action="supplier.created",
                object_type="Supplier", object_id=str(supplier.pk),
                description=f"Fournisseur ajouté : {supplier.name}",
            )
            messages.success(request, f"{supplier.name} a été ajouté aux fournisseurs.")
            return redirect(f"/fournisseurs/?business={membership.business_id}")

    suppliers = Supplier.objects.filter(business=membership.business, is_active=True)
    return render(request, "inventory/suppliers.html", {
        "memberships": memberships, "membership": membership, "form": form,
        "suppliers": suppliers,
    })


@login_required(login_url="stock-login")
@require_http_methods(["GET", "POST"])
def purchase_orders_page(request):
    memberships, membership = chosen_business(request)
    if not membership:
        return render(request, "inventory/empty_business.html")
    if membership.role not in MANAGER_ROLES:
        return HttpResponseForbidden("Droits de gestion requis.")

    business = membership.business
    suppliers = Supplier.objects.filter(business=business, is_active=True)
    products = Product.objects.filter(business=business, is_active=True).annotate(
        stock=Coalesce(Sum("movements__quantity_delta"), Decimal("0"), output_field=DecimalField())
    )
    if request.method == "POST":
        try:
            supplier = suppliers.get(pk=request.POST.get("supplier_id"))
        except (Supplier.DoesNotExist, ValueError, TypeError):
            supplier = None
        parsed_lines = []
        invalid_quantity = False
        for product in products:
            raw_packages = request.POST.get(f"packages_{product.pk}", "").strip()
            if not raw_packages or raw_packages == "0":
                continue
            try:
                packages = int(raw_packages)
                if not 0 < packages <= 1_000_000:
                    raise ValueError
            except (ValueError, TypeError):
                invalid_quantity = True
                break
            parsed_lines.append((product, packages))

        if supplier is None:
            messages.error(request, "Choisis un fournisseur de cette boutique.")
        elif invalid_quantity:
            messages.error(request, "Chaque quantité doit être un nombre entier de colis positif.")
        elif not parsed_lines:
            messages.error(request, "Ajoute au moins un produit à la commande.")
        else:
            with transaction.atomic():
                order = PurchaseOrder.objects.create(
                    business=business, supplier=supplier, created_by=request.user,
                    expected_at=timezone.localdate() + timedelta(days=supplier.lead_time_days),
                )
                PurchaseOrderLine.objects.bulk_create([
                    PurchaseOrderLine(
                        order=order, product=product, packages=packages,
                        units_per_package=product.units_per_purchase,
                        purchase_price=product.purchase_price,
                    )
                    for product, packages in parsed_lines
                ])
                AuditLog.objects.create(
                    business=business, actor=request.user, action="purchase_order.draft",
                    object_type="PurchaseOrder", object_id=str(order.pk),
                    description=f"Brouillon de commande #{order.pk} créé",
                )
            messages.success(request, f"Le brouillon de commande #{order.pk} est prêt.")
            return redirect(f"/commandes/?business={business.pk}")

    orders = list(PurchaseOrder.objects.filter(business=business).select_related(
        "supplier", "created_by",
    ).prefetch_related("lines__product")[:100])
    for order in orders:
        order.total_amount = sum(
            (line.packages * line.purchase_price for line in order.lines.all()), Decimal("0")
        )
    return render(request, "inventory/purchase_orders.html", {
        "memberships": memberships, "membership": membership, "suppliers": suppliers,
        "products": products, "orders": orders,
    })


@login_required(login_url="stock-login")
@require_POST
def purchase_order_action(request, order_id, action):
    with transaction.atomic():
        order = PurchaseOrder.objects.select_for_update().select_related(
            "business", "supplier",
        ).filter(pk=order_id).first()
        if not order or not Membership.objects.filter(
            user=request.user, business=order.business, is_active=True,
            business__is_active=True, role__in=MANAGER_ROLES,
        ).exists():
            return HttpResponseForbidden("Droits de gestion requis.")

        if action == "order" and order.status == PurchaseOrder.Status.DRAFT:
            order.status = PurchaseOrder.Status.ORDERED
            order.ordered_at = timezone.now()
            order.save(update_fields=["status", "ordered_at"])
        elif action == "receive" and order.status == PurchaseOrder.Status.ORDERED:
            for line in order.lines.select_related("product"):
                StockMovement.objects.create(
                    business=order.business, product=line.product,
                    movement_type=StockMovement.Type.IN,
                    quantity_delta=line.packages * line.units_per_package,
                    unit_cost=line.purchase_price / line.units_per_package,
                    note=f"Réception commande #{order.pk}", created_by=request.user,
                )
            order.status = PurchaseOrder.Status.RECEIVED
            order.received_at = timezone.now()
            order.save(update_fields=["status", "received_at"])
        else:
            messages.error(request, "Cette commande ne peut plus effectuer cette étape.")
            return redirect(f"/commandes/?business={order.business_id}")

        AuditLog.objects.create(
            business=order.business, actor=request.user,
            action=f"purchase_order.{action}", object_type="PurchaseOrder",
            object_id=str(order.pk), description=f"Commande #{order.pk} : {order.get_status_display()}",
        )
    messages.success(request, f"Commande #{order.pk} : {order.get_status_display().lower()}.")
    return redirect(f"/commandes/?business={order.business_id}")


@login_required(login_url="stock-login")
def ledger_page(request):
    memberships, membership = chosen_business(request)
    if not membership:
        return render(request, "inventory/empty_business.html")
    movements = StockMovement.objects.filter(business=membership.business).select_related("product", "created_by")[:250]
    return render(request, "inventory/ledger.html", {"memberships": memberships, "membership": membership, "movements": movements})


@login_required(login_url="stock-login")
def transfers_page(request):
    memberships, membership = chosen_business(request)
    if not membership:
        return render(request, "inventory/empty_business.html")
    business = membership.business
    transfers = (StockTransfer.objects.filter(source_business=business) | StockTransfer.objects.filter(destination_business=business)).select_related("source_business", "destination_business", "created_by", "received_by").prefetch_related("lines__source_product", "lines__destination_product").distinct()[:100]
    other_businesses = Business.objects.filter(memberships__user=request.user, memberships__is_active=True, is_active=True).exclude(pk=business.pk).distinct()
    products = Product.objects.filter(business=business, is_active=True)
    products = products.annotate(stock=Coalesce(Sum("movements__quantity_delta"), Decimal("0"), output_field=DecimalField()))
    destination_id = request.GET.get("destination", "")
    destination_products = Product.objects.none()
    if destination_id and other_businesses.filter(pk=destination_id).exists():
        destination_products = Product.objects.filter(business_id=destination_id, is_active=True)
    return render(request, "inventory/transfers.html", {"memberships": memberships, "membership": membership, "transfers": transfers, "other_businesses": other_businesses, "products": products, "destination_products": destination_products, "destination_id": destination_id})


@login_required(login_url="stock-login")
@require_POST
def transfer_create_page(request):
    memberships, membership = chosen_business(request)
    if not membership:
        return HttpResponseForbidden("Boutique inaccessible.")
    try:
        destination_id = int(request.POST.get("destination_business_id", ""))
        lines = []
        for key, value in request.POST.items():
            if key.startswith("quantity_") and value.strip():
                product_id = int(key.removeprefix("quantity_"))
                destination_product_id = int(request.POST.get(f"destination_product_{product_id}", ""))
                lines.append({"source_product_id": product_id, "destination_product_id": destination_product_id, "quantity": value})
        transfer = create_transfer(user=request.user, source_business_id=membership.business_id,
            destination_business_id=destination_id, lines=lines, note=request.POST.get("note", ""))
        messages.success(request, f"Transfert #{transfer.pk} envoyé. Le stock de départ est réservé.")
    except (InventoryError, ValueError, TypeError) as exc:
        messages.error(request, str(exc) or "Complète les informations du transfert.")
    return redirect(f"/transferts/?business={membership.business_id}")


@login_required(login_url="stock-login")
@require_POST
def transfer_receive_page(request, transfer_id):
    try:
        transfer = receive_transfer(user=request.user, transfer_id=transfer_id)
        messages.success(request, f"Transfert #{transfer.pk} réceptionné et ajouté au stock.")
        return redirect(f"/transferts/?business={transfer.destination_business_id}")
    except InventoryError as exc:
        messages.error(request, str(exc))
        return redirect("stock-transfers")


@login_required(login_url="stock-login")
@require_POST
def transfer_cancel_page(request, transfer_id):
    try:
        transfer = cancel_transfer(user=request.user, transfer_id=transfer_id)
        messages.success(request, f"Transfert #{transfer.pk} annulé ; le stock est revenu dans la boutique de départ.")
        return redirect(f"/transferts/?business={transfer.source_business_id}")
    except InventoryError as exc:
        messages.error(request, str(exc))
        return redirect("stock-transfers")


@login_required(login_url="stock-login")
def audit_page(request):
    memberships, membership = chosen_business(request)
    if not membership:
        return render(request, "inventory/empty_business.html")
    if membership.role == Membership.Role.CASHIER:
        return HttpResponseForbidden("Droits de gestion requis.")
    entries = AuditLog.objects.filter(business=membership.business).select_related("actor")[:250]
    return render(request, "inventory/audit.html", {"memberships": memberships, "membership": membership, "entries": entries})


@login_required(login_url="stock-login")
def reorder_page(request):
    memberships, membership = chosen_business(request)
    if not membership:
        return render(request, "inventory/empty_business.html")
    if membership.role == Membership.Role.CASHIER:
        return HttpResponseForbidden("Droits de gestion requis.")
    products = Product.objects.filter(business=membership.business, is_active=True).annotate(
        stock=Coalesce(Sum("movements__quantity_delta"), Decimal("0"))
    )
    low = sorted((product for product in products if product.stock <= product.reorder_level),
                 key=lambda item: (item.stock - item.reorder_level, item.name))
    sold_rows = StockMovement.objects.filter(business=membership.business,
        movement_type=StockMovement.Type.SALE,
        created_at__gte=timezone.now() - timedelta(days=30)).values("product_id").annotate(sold=Sum("quantity_delta"))
    sold_by_product = {row["product_id"]: abs(row["sold"] or Decimal("0")) for row in sold_rows}
    budget_value = request.GET.get("budget", "")
    budget = None
    suggestions = []
    try:
        budget = Decimal(budget_value) if budget_value else None
        if budget is not None and budget < 0:
            budget = None
    except Exception:
        budget = None
    remaining = budget
    for product in low:
        avg_daily = sold_by_product.get(product.pk, Decimal("0")) / Decimal("30")
        target = max(product.reorder_level * 2, avg_daily * Decimal("14"), Decimal("1"))
        missing = max(target - product.stock, Decimal("0"))
        unit_cost = product.purchase_price / product.units_per_purchase
        suggested_packages = (missing / product.units_per_purchase).to_integral_value(rounding="ROUND_CEILING")
        amount = suggested_packages * product.purchase_price
        if remaining is not None:
            packages_in_budget = (remaining / product.purchase_price).to_integral_value(rounding="ROUND_FLOOR") if product.purchase_price > 0 else suggested_packages
            suggested_packages = min(suggested_packages, packages_in_budget)
            amount = suggested_packages * product.purchase_price
            remaining -= amount
        suggestions.append({"product": product, "packages": suggested_packages,
                            "quantity": suggested_packages * product.units_per_purchase,
                            "unit_cost": unit_cost, "amount": amount,
                            "average_daily_sales": avg_daily, "target_stock": target})
    text = "Bonjour, voici notre proposition de réapprovisionnement :\n" + "\n".join(
        f"- {item['product'].name}: {item['packages']} {item['product'].purchase_unit}" for item in suggestions if item["packages"] > 0
    )
    whatsapp_url = "https://wa.me/?text=" + quote(text)
    return render(request, "inventory/reorder.html", {"memberships": memberships, "membership": membership,
        "budget": budget_value, "suggestions": suggestions, "whatsapp_url": whatsapp_url,
        "remaining": remaining})
