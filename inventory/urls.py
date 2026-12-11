from django.urls import path

from .views import (AuditListView, DashboardView, MovementListCreateView,
                    ProductDetailView, ProductListCreateView, TransferCancelView,
                    TransferListCreateView, TransferReceiveView, SupplierListCreateView,
                    PurchaseOrderListCreateView, PurchaseOrderActionView)

urlpatterns = [
    path("dashboard/", DashboardView.as_view(), name="inventory-dashboard"),
    path("products/", ProductListCreateView.as_view(), name="inventory-products"),
    path("products/<int:product_id>/", ProductDetailView.as_view(), name="inventory-product-detail"),
    path("movements/", MovementListCreateView.as_view(), name="inventory-movements"),
    path("transfers/", TransferListCreateView.as_view(), name="inventory-transfers"),
    path("transfers/<int:transfer_id>/receive/", TransferReceiveView.as_view(), name="inventory-transfer-receive"),
    path("transfers/<int:transfer_id>/cancel/", TransferCancelView.as_view(), name="inventory-transfer-cancel"),
    path("audit/", AuditListView.as_view(), name="inventory-audit"),
    path("suppliers/", SupplierListCreateView.as_view(), name="inventory-suppliers"),
    path("purchase-orders/", PurchaseOrderListCreateView.as_view(), name="inventory-purchase-orders"),
    path("purchase-orders/<int:order_id>/<str:action>/", PurchaseOrderActionView.as_view(), name="inventory-purchase-order-action"),
]
