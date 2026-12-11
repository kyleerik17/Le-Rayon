import 'package:flutter/foundation.dart';

import 'api_client.dart';
import 'models.dart';
import 'stock_repository.dart';

enum AppStatus { loading, signedOut, ready, connectionProblem, noBusiness }

enum MovementSubmissionResult { recorded, queuedOffline }

class StockProController extends ChangeNotifier {
  StockProController(this.repository);

  final StockRepository repository;
  AppStatus status = AppStatus.loading;
  MemberProfile? user;
  List<BusinessSpace> businesses = const [];
  BusinessSpace? business;
  StockDashboard? dashboard;
  List<StockProduct> products = const [];
  List<StockMovement> movements = const [];
  List<StockTransfer> transfers = const [];
  List<StockSupplier> suppliers = const [];
  List<StockPurchaseOrder> purchaseOrders = const [];
  List<AuditEntry> auditEntries = const [];
  int selectedTab = 0;
  int pendingSales = 0;
  bool isRefreshing = false;
  bool isSavingMovement = false;
  String? errorMessage;
  String? noticeMessage;
  int _productRequestVersion = 0;

  bool get canManageStock =>
      business?.role == 'owner' ||
      business?.role == 'manager' ||
      business?.role == 'stock';

  Future<void> bootstrap() async {
    status = AppStatus.loading;
    errorMessage = null;
    notifyListeners();
    try {
      if (!await repository.api.hasSession) {
        status = AppStatus.signedOut;
        notifyListeners();
        return;
      }
      user = await repository.profile();
      businesses = await repository.businesses();
      if (businesses.isEmpty) {
        status = AppStatus.noBusiness;
        notifyListeners();
        return;
      }
      business = businesses.first;
      status = AppStatus.ready;
      await _loadDashboard();
      pendingSales = await repository.pendingCount(user!.id);
      await synchronizePendingSales(showNotice: false);
    } on NetworkUnavailable {
      status = await repository.api.hasSession
          ? AppStatus.connectionProblem
          : AppStatus.signedOut;
      errorMessage =
          'LE RAYON ne parvient pas à joindre le serveur. Vérifie qu’il est lancé et accessible depuis ce téléphone.';
    } on ApiException catch (error) {
      if (error.statusCode == 401) {
        await repository.api.signOut();
        status = AppStatus.signedOut;
      } else {
        status = AppStatus.connectionProblem;
        errorMessage = error.message;
      }
    } catch (_) {
      status = AppStatus.connectionProblem;
      errorMessage =
          'Les informations de ton espace n’ont pas pu être chargées.';
    }
    notifyListeners();
  }

  Future<void> signIn(String email, String password) async {
    try {
      await repository.api.signIn(email, password);
      await bootstrap();
    } catch (error) {
      throw _friendly(error);
    }
  }

  Future<void> register({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    required String businessName,
    String phone = '',
  }) async {
    try {
      await repository.api.register(
        email: email,
        password: password,
        firstName: firstName,
        lastName: lastName,
        businessName: businessName,
        phone: phone,
      );
      await bootstrap();
    } catch (error) {
      throw _friendly(error);
    }
  }

  Future<void> signOut() async {
    await repository.api.signOut();
    _productRequestVersion++;
    user = null;
    business = null;
    businesses = const [];
    dashboard = null;
    products = const [];
    movements = const [];
    transfers = const [];
    suppliers = const [];
    purchaseOrders = const [];
    auditEntries = const [];
    pendingSales = 0;
    status = AppStatus.signedOut;
    notifyListeners();
  }

  Future<void> selectBusiness(BusinessSpace value) async {
    _productRequestVersion++;
    business = value;
    dashboard = null;
    products = const [];
    movements = const [];
    transfers = const [];
    suppliers = const [];
    purchaseOrders = const [];
    notifyListeners();
    await refreshCurrent();
  }

  void selectTab(int index) {
    selectedTab = index;
    notifyListeners();
  }

  Future<void> refreshCurrent() async {
    if (business == null) return;
    isRefreshing = true;
    notifyListeners();
    try {
      switch (selectedTab) {
        case 0:
          await _loadDashboard();
          break;
        case 1:
          products = await repository.products(business!.id);
          break;
        case 2:
          await _loadActivity();
          break;
        case 3:
          await _loadProfileData();
          break;
      }
      errorMessage = null;
    } catch (error) {
      errorMessage = _friendly(error);
    } finally {
      isRefreshing = false;
      notifyListeners();
    }
  }

  Future<void> loadProducts({String query = ''}) async {
    if (business == null) return;
    final businessId = business!.id;
    final requestVersion = ++_productRequestVersion;
    try {
      final result = await repository.products(businessId, query: query);
      if (requestVersion != _productRequestVersion ||
          business?.id != businessId) {
        return;
      }
      products = result;
      errorMessage = null;
    } catch (error) {
      if (requestVersion != _productRequestVersion ||
          business?.id != businessId) {
        return;
      }
      errorMessage = _friendly(error);
    }
    notifyListeners();
  }

  Future<void> loadProfileData() async {
    if (business == null) return;
    try {
      await _loadProfileData();
      movements = await repository.movements(business!.id);
      errorMessage = null;
    } catch (error) {
      errorMessage = _friendly(error);
    }
    notifyListeners();
  }

  Future<void> loadActivity({String? type}) async {
    if (business == null) return;
    try {
      movements = await repository.movements(business!.id, type: type);
      errorMessage = null;
    } catch (error) {
      errorMessage = _friendly(error);
    }
    notifyListeners();
  }

  Future<void> _loadDashboard() async {
    final result = await Future.wait([
      repository.dashboard(business!.id),
      repository.products(business!.id),
    ]);
    dashboard = result[0] as StockDashboard;
    products = result[1] as List<StockProduct>;
    movements = dashboard!.recentMovements;
  }

  Future<void> _loadActivity() async {
    final result = await Future.wait([
      repository.movements(business!.id),
      repository.dashboard(business!.id),
      repository.products(business!.id),
    ]);
    movements = result[0] as List<StockMovement>;
    dashboard = result[1] as StockDashboard;
    products = result[2] as List<StockProduct>;
  }

  Future<void> _loadProfileData() async {
    final result = await Future.wait([
      repository.transfers(business!.id),
      repository.audit(business!.id),
      repository.suppliers(business!.id),
      repository.purchaseOrders(business!.id),
    ]);
    transfers = result[0] as List<StockTransfer>;
    auditEntries = result[1] as List<AuditEntry>;
    suppliers = result[2] as List<StockSupplier>;
    purchaseOrders = result[3] as List<StockPurchaseOrder>;
    pendingSales = await repository.pendingCount(user!.id);
  }

  Future<void> createSupplier({
    required String name,
    String phone = '',
    required int leadDays,
  }) async {
    if (business == null) return;
    final created = await repository.createSupplier(
      business!.id,
      name: name,
      phone: phone,
      leadDays: leadDays,
    );
    suppliers = [...suppliers.where((item) => item.id != created.id), created]
      ..sort((a, b) => a.name.compareTo(b.name));
    notifyListeners();
  }

  Future<void> loadPurchasingData() async {
    if (business == null) return;
    final result = await Future.wait([
      repository.suppliers(business!.id),
      repository.purchaseOrders(business!.id),
    ]);
    suppliers = result[0] as List<StockSupplier>;
    purchaseOrders = result[1] as List<StockPurchaseOrder>;
    notifyListeners();
  }

  Future<void> createSuggestedOrder(StockRadarItem item, int supplierId) async {
    if (business == null) return;
    final created = await repository.createPurchaseOrder(
      business!.id,
      supplierId,
      [
        {
          'product_id': item.productId,
          'packages': item.recommendedPackages < 1
              ? 1
              : item.recommendedPackages,
        },
      ],
    );
    purchaseOrders = [created, ...purchaseOrders];
    notifyListeners();
  }

  Future<void> updatePurchaseOrder(int orderId, String action) async {
    final updated = await repository.purchaseOrderAction(orderId, action);
    if (business != null) {
      purchaseOrders = [
        for (final order in purchaseOrders)
          order.id == orderId ? updated : order,
      ];
      if (action == 'receive') await _loadDashboard();
    }
    notifyListeners();
  }

  Future<MovementSubmissionResult> submitMovement({
    required StockProduct product,
    required String type,
    required double quantity,
    required String unit,
    String note = '',
    String? direction,
  }) async {
    if (business == null || user == null) {
      throw const ApiException('Choisis une boutique avant de continuer.');
    }
    isSavingMovement = true;
    errorMessage = null;
    noticeMessage = null;
    notifyListeners();
    try {
      final queued = await repository.submitMovement(
        userId: user!.id,
        businessId: business!.id,
        productId: product.id,
        type: type,
        quantity: quantity,
        unit: unit,
        note: note,
        adjustmentDirection: direction,
      );
      pendingSales = await repository.pendingCount(user!.id);
      if (queued) {
        return MovementSubmissionResult.queuedOffline;
      } else {
        await _refreshAfterWrite();
        return MovementSubmissionResult.recorded;
      }
    } catch (error) {
      errorMessage = _friendly(error);
      rethrow;
    } finally {
      isSavingMovement = false;
      notifyListeners();
    }
  }

  Future<void> refreshDataAfterMovement() async {
    if (business == null) return;
    await _loadDashboard();
    if (selectedTab == 2) await _loadActivity();
    notifyListeners();
  }

  Future<void> _refreshAfterWrite({bool includeProfile = false}) async {
    try {
      if (includeProfile) await _loadProfileData();
      await _loadDashboard();
      if (selectedTab == 2) await _loadActivity();
    } catch (error) {
      // The write already succeeded; report refresh trouble separately.
      errorMessage = _friendly(error);
    }
    notifyListeners();
  }

  Future<bool> receiveTransfer(int transferId) async {
    errorMessage = null;
    try {
      await repository.receiveTransfer(transferId);
      await _refreshAfterWrite(includeProfile: true);
      return true;
    } catch (error) {
      errorMessage = _friendly(error);
      notifyListeners();
      return false;
    }
  }

  Future<bool> cancelTransfer(int transferId) async {
    errorMessage = null;
    try {
      await repository.cancelTransfer(transferId);
      await _refreshAfterWrite(includeProfile: true);
      return true;
    } catch (error) {
      errorMessage = _friendly(error);
      notifyListeners();
      return false;
    }
  }

  Future<void> createTransfer({
    required int destinationBusinessId,
    required int sourceProductId,
    required int destinationProductId,
    required double quantity,
    String note = '',
  }) async {
    if (business == null) return;
    errorMessage = null;
    try {
      await repository.createTransfer(
        sourceBusinessId: business!.id,
        destinationBusinessId: destinationBusinessId,
        note: note,
        lines: [
          {
            'source_product_id': sourceProductId,
            'destination_product_id': destinationProductId,
            'quantity': quantity.toStringAsFixed(3),
          },
        ],
      );
      await _refreshAfterWrite(includeProfile: true);
    } catch (error) {
      errorMessage = _friendly(error);
      rethrow;
    }
    notifyListeners();
  }

  Future<void> createProduct(Map<String, dynamic> details) async {
    if (business == null) return;
    errorMessage = null;
    try {
      await repository.createProduct(business!.id, details);
      await _refreshAfterWrite();
    } catch (error) {
      errorMessage = _friendly(error);
      rethrow;
    }
    notifyListeners();
  }

  Future<void> synchronizePendingSales({bool showNotice = true}) async {
    if (user == null) return;
    try {
      final count = await repository.syncOfflineSales(user!.id);
      pendingSales = await repository.pendingCount(user!.id);
      if (count > 0) {
        if (showNotice)
          noticeMessage =
              '$count vente${count > 1 ? 's' : ''} synchronisée${count > 1 ? 's' : ''}.';
        await _loadDashboard();
      }
    } on NetworkUnavailable {
      // Keep queued sales and show the local stock view.
    } on ApiException catch (error) {
      errorMessage =
          'Une vente en attente doit être vérifiée : ${error.message}';
    }
    notifyListeners();
  }

  Future<void> clearPendingSales() async {
    if (user == null) return;
    await repository.clearOfflineSales(user!.id);
    pendingSales = 0;
    notifyListeners();
  }

  String _friendly(Object error) => switch (error) {
    ApiException apiError => apiError.message,
    NetworkUnavailable() =>
      'Connexion au serveur indisponible. Vérifie le Wi-Fi et l’adresse du serveur.',
    _ => 'Une erreur est survenue. Réessaie dans un instant.',
  };
}
