from django.contrib import admin
from django.urls import include, path
from accounts.views import LoginTokenView, RefreshTokenView
from inventory import web_views

urlpatterns = [
    path("admin/", admin.site.urls),
    path("api/auth/", include("accounts.urls")),
    path("api/auth/token/", LoginTokenView.as_view(), name="token_obtain_pair"),
    path("api/auth/token/refresh/", RefreshTokenView.as_view(), name="token_refresh"),
    path("api/businesses/", include("businesses.urls")),
    path("api/inventory/", include("inventory.urls")),
    path("", web_views.dashboard, name="stock-dashboard"),
    path("offline/", web_views.offline_page, name="stock-offline"),
    path("service-worker.js", web_views.service_worker, name="stock-service-worker"),
    path("connexion/", web_views.sign_in, name="stock-login"),
    path("deconnexion/", web_views.sign_out, name="stock-logout"),
    path("produits/", web_views.products_page, name="stock-products"),
    path("produits/ajouter/", web_views.product_create, name="stock-product-create"),
    path("mouvement/", web_views.movement_create, name="stock-movement-create"),
    path("journal/", web_views.ledger_page, name="stock-ledger"),
    path("transferts/", web_views.transfers_page, name="stock-transfers"),
    path("transferts/ajouter/", web_views.transfer_create_page, name="stock-transfer-create"),
    path("transferts/<int:transfer_id>/receptionner/", web_views.transfer_receive_page, name="stock-transfer-receive"),
    path("transferts/<int:transfer_id>/annuler/", web_views.transfer_cancel_page, name="stock-transfer-cancel"),
    path("fournisseurs/", web_views.suppliers_page, name="stock-suppliers"),
    path("commandes/", web_views.purchase_orders_page, name="stock-purchase-orders"),
    path("commandes/<int:order_id>/<str:action>/", web_views.purchase_order_action, name="stock-purchase-order-action"),
    path("historique/", web_views.audit_page, name="stock-audit"),
    path("reapprovisionnement/", web_views.reorder_page, name="stock-reorder"),
]
