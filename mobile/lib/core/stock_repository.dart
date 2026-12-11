import 'dart:convert';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api_client.dart';
import 'models.dart';

class StockRepository {
  StockRepository(
    this.api, {
    SharedPreferencesAsync? preferences,
    FlutterSecureStorage? secureStorage,
  }) : _preferences = preferences ?? SharedPreferencesAsync(),
       _secureStorage = secureStorage ?? const FlutterSecureStorage();

  final ApiClient api;
  final SharedPreferencesAsync _preferences;
  final FlutterSecureStorage _secureStorage;

  Future<MemberProfile> profile() async =>
      MemberProfile.fromJson(await api.get('auth/me/') as Map<String, dynamic>);

  Future<List<BusinessSpace>> businesses() async {
    final payload = await api.get('businesses/mine/');
    return _asMaps(payload).map(BusinessSpace.fromJson).toList();
  }

  Future<StockDashboard> dashboard(int businessId) async =>
      StockDashboard.fromJson(
        await api.get(
              'inventory/dashboard/',
              query: {'business_id': '$businessId'},
            )
            as Map<String, dynamic>,
      );

  Future<List<StockProduct>> products(
    int businessId, {
    String query = '',
  }) async {
    final params = <String, String>{'business_id': '$businessId'};
    if (query.trim().isNotEmpty) params['q'] = query.trim();
    final payload = await api.get('inventory/products/', query: params);
    return _asMaps(payload).map(StockProduct.fromJson).toList();
  }

  Future<List<StockMovement>> movements(int businessId, {String? type}) async {
    final query = <String, String>{'business_id': '$businessId'};
    if (type != null) query['type'] = type;
    return _asMaps(
      await api.get('inventory/movements/', query: query),
    ).map(StockMovement.fromJson).toList();
  }

  Future<List<StockTransfer>> transfers(int businessId) async => _asMaps(
    await api.get(
      'inventory/transfers/',
      query: {'business_id': '$businessId'},
    ),
  ).map(StockTransfer.fromJson).toList();

  Future<List<AuditEntry>> audit(int businessId) async => _asMaps(
    await api.get('inventory/audit/', query: {'business_id': '$businessId'}),
  ).map(AuditEntry.fromJson).toList();

  Future<List<StockSupplier>> suppliers(int businessId) async => _asMaps(
    await api.get(
      'inventory/suppliers/',
      query: {'business_id': '$businessId'},
    ),
  ).map(StockSupplier.fromJson).toList();

  Future<List<StockPurchaseOrder>> purchaseOrders(int businessId) async =>
      _asMaps(
        await api.get(
          'inventory/purchase-orders/',
          query: {'business_id': '$businessId'},
        ),
      ).map(StockPurchaseOrder.fromJson).toList();

  Future<StockSupplier> createSupplier(
    int businessId, {
    required String name,
    String phone = '',
    required int leadDays,
  }) async => StockSupplier.fromJson(
    await api.post('inventory/suppliers/', {
          'business_id': businessId,
          'name': name,
          'phone': phone,
          'lead_time_days': leadDays,
        })
        as Map<String, dynamic>,
  );

  Future<StockPurchaseOrder> createPurchaseOrder(
    int businessId,
    int supplierId,
    List<Map<String, dynamic>> lines,
  ) async => StockPurchaseOrder.fromJson(
    await api.post('inventory/purchase-orders/', {
          'business_id': businessId,
          'supplier_id': supplierId,
          'lines': lines,
        })
        as Map<String, dynamic>,
  );

  Future<StockPurchaseOrder> purchaseOrderAction(
    int orderId,
    String action,
  ) async => StockPurchaseOrder.fromJson(
    await api.post('inventory/purchase-orders/$orderId/$action/', const {})
        as Map<String, dynamic>,
  );

  Future<void> receiveTransfer(int transferId) async =>
      api.post('inventory/transfers/$transferId/receive/', const {});
  Future<void> cancelTransfer(int transferId) async =>
      api.post('inventory/transfers/$transferId/cancel/', const {});
  Future<void> createTransfer({
    required int sourceBusinessId,
    required int destinationBusinessId,
    required List<Map<String, dynamic>> lines,
    String note = '',
  }) async {
    await api.post('inventory/transfers/', {
      'source_business_id': sourceBusinessId,
      'destination_business_id': destinationBusinessId,
      'note': note.trim(),
      'lines': lines,
    });
  }

  Future<void> createProduct(
    int businessId,
    Map<String, dynamic> details,
  ) async =>
      api.post('inventory/products/', {'business_id': businessId, ...details});

  Future<void> createMovement({
    required int businessId,
    required int productId,
    required String type,
    required double quantity,
    required String unit,
    String note = '',
    String? adjustmentDirection,
    String? clientId,
  }) async {
    final payload = <String, dynamic>{
      'business_id': businessId,
      'product_id': productId,
      'movement_type': type,
      'quantity': quantity.toStringAsFixed(3),
      'unit': unit,
      'note': note.trim(),
      'client_id': clientId ?? _uuid(),
    };
    if (adjustmentDirection != null)
      payload['adjustment_direction'] = adjustmentDirection;
    await api.post('inventory/movements/', payload);
  }

  Future<bool> submitMovement({
    required int userId,
    required int businessId,
    required int productId,
    required String type,
    required double quantity,
    required String unit,
    String note = '',
    String? adjustmentDirection,
  }) async {
    final clientId = _uuid();
    try {
      await createMovement(
        businessId: businessId,
        productId: productId,
        type: type,
        quantity: quantity,
        unit: unit,
        note: note,
        adjustmentDirection: adjustmentDirection,
        clientId: clientId,
      );
      return false;
    } on NetworkUnavailable {
      if (type != 'sale') rethrow;
      await queueOfflineSale(
        userId: userId,
        businessId: businessId,
        productId: productId,
        quantity: quantity,
        unit: unit,
        note: note,
        clientId: clientId,
      );
      return true;
    }
  }

  Future<void> queueOfflineSale({
    required int userId,
    required int businessId,
    required int productId,
    required double quantity,
    required String unit,
    String note = '',
    required String clientId,
  }) async {
    final key = _queueKey(userId);
    final queue = await _readQueue(key);
    queue.add({
      'business_id': businessId,
      'product_id': productId,
      'movement_type': 'sale',
      'quantity': quantity.toStringAsFixed(3),
      'unit': unit,
      'note': note.trim(),
      'client_id': clientId,
    });
    await _secureStorage.write(key: key, value: jsonEncode(queue));
  }

  Future<int> pendingCount(int userId) async =>
      (await _readQueue(_queueKey(userId))).length;

  Future<int> syncOfflineSales(int userId) async {
    final key = _queueKey(userId);
    final queue = await _readQueue(key);
    var sent = 0;
    while (queue.isNotEmpty) {
      try {
        await api.post('inventory/movements/', queue.first);
        queue.removeAt(0);
        sent++;
        await _secureStorage.write(key: key, value: jsonEncode(queue));
      } on NetworkUnavailable {
        break;
      } on ApiException {
        // Keep a rejected sale locally so the user can inspect it instead of losing it.
        break;
      }
    }
    return sent;
  }

  Future<void> clearOfflineSales(int userId) async {
    final key = _queueKey(userId);
    await _secureStorage.delete(key: key);
    await _preferences.remove(key);
  }

  Future<List<Map<String, dynamic>>> _readQueue(String key) async {
    final secureValue = await _secureStorage.read(key: key);
    final raw = secureValue ?? await _preferences.getString(key);
    if (raw == null || raw.isEmpty) return [];
    try {
      final data = jsonDecode(raw);
      final List<Map<String, dynamic>> queue = data is List
          ? data
                .whereType<Map>()
                .map((item) => Map<String, dynamic>.from(item))
                .toList()
          : <Map<String, dynamic>>[];
      if (secureValue == null) {
        await _secureStorage.write(key: key, value: jsonEncode(queue));
        await _preferences.remove(key);
      }
      return queue;
    } on FormatException {
      await _preferences.remove(key);
      await _secureStorage.delete(key: key);
      return [];
    }
  }

  String _queueKey(int userId) => 'stockpro.pending.sales.$userId';

  String _uuid() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes
        .map((value) => value.toRadixString(16).padLeft(2, '0'))
        .join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }
}

List<Map<String, dynamic>> _asMaps(dynamic payload) => payload is List
    ? payload
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList()
    : <Map<String, dynamic>>[];
