class BusinessSpace {
  const BusinessSpace({
    required this.id,
    required this.name,
    required this.currency,
    required this.role,
  });
  final int id;
  final String name;
  final String currency;
  final String role;

  factory BusinessSpace.fromJson(Map<String, dynamic> json) => BusinessSpace(
    id: _integer(json['id']),
    name: _string(json['name'], fallback: 'Ma boutique'),
    currency: _string(json['currency'], fallback: 'XOF'),
    role: _string(json['role'], fallback: 'cashier'),
  );
}

class MemberProfile {
  const MemberProfile({
    required this.id,
    required this.email,
    this.firstName = '',
    this.lastName = '',
  });
  final int id;
  final String email;
  final String firstName;
  final String lastName;

  factory MemberProfile.fromJson(Map<String, dynamic> json) => MemberProfile(
    id: _integer(json['id']),
    email: _string(json['email']),
    firstName: _string(json['first_name']),
    lastName: _string(json['last_name']),
  );

  String get displayName => '$firstName $lastName'.trim().isEmpty
      ? email
      : '$firstName $lastName'.trim();
}

class StockProduct {
  const StockProduct({
    required this.id,
    required this.name,
    required this.stock,
    required this.reorderLevel,
    required this.baseUnit,
    required this.purchaseUnit,
    required this.unitsPerPurchase,
    required this.purchasePrice,
    required this.salePrice,
    this.sku = '',
    this.category = '',
  });

  final int id;
  final String name;
  final String sku;
  final String category;
  final double stock;
  final double reorderLevel;
  final String baseUnit;
  final String purchaseUnit;
  final double unitsPerPurchase;
  final double purchasePrice;
  final double salePrice;

  bool get isLow => stock <= reorderLevel;

  factory StockProduct.fromJson(Map<String, dynamic> json) => StockProduct(
    id: _integer(json['id']),
    name: _string(json['name'], fallback: 'Produit'),
    sku: _string(json['sku']),
    category: _string(json['category']),
    stock: _number(json['stock']),
    reorderLevel: _number(json['reorder_level']),
    baseUnit: _string(json['base_unit'], fallback: 'unité'),
    purchaseUnit: _string(json['purchase_unit'], fallback: 'unité'),
    unitsPerPurchase: _number(json['units_per_purchase'], fallback: 1),
    purchasePrice: _number(json['purchase_price']),
    salePrice: _number(json['sale_price']),
  );
}

class StockDashboard {
  const StockDashboard({
    required this.productCount,
    required this.lowStockCount,
    required this.stockValue,
    required this.revenue30d,
    required this.grossProfit30d,
    this.salesLast7Days = const [],
    this.salesTrendPercent7d,
    required this.lowStock,
    required this.recentMovements,
    this.reorderRadar = const [],
  });

  final int productCount;
  final int lowStockCount;
  final double stockValue;
  final double revenue30d;
  final double grossProfit30d;
  final List<double> salesLast7Days;
  final double? salesTrendPercent7d;
  final List<StockProduct> lowStock;
  final List<StockMovement> recentMovements;
  final List<StockRadarItem> reorderRadar;

  factory StockDashboard.fromJson(Map<String, dynamic> json) => StockDashboard(
    productCount: _integer(json['product_count']),
    lowStockCount: _integer(json['low_stock_count']),
    stockValue: _number(json['stock_value_estimate']),
    revenue30d: _number(json['sales_revenue_30d']),
    grossProfit30d: _number(json['gross_profit_estimate_30d']),
    salesLast7Days: _numbers(json['sales_last_7_days']),
    salesTrendPercent7d: json['sales_trend_percent_7d'] == null
        ? null
        : _number(json['sales_trend_percent_7d']),
    lowStock: _maps(json['low_stock']).map(StockProduct.fromJson).toList(),
    recentMovements: _maps(
      json['recent_movements'],
    ).map(StockMovement.fromJson).toList(),
    reorderRadar: _maps(
      json['reorder_radar'],
    ).map(StockRadarItem.fromJson).toList(),
  );
}

class StockRadarItem {
  const StockRadarItem({
    required this.productId,
    required this.productName,
    required this.stock,
    required this.baseUnit,
    required this.purchaseUnit,
    required this.recommendedPackages,
    required this.recommendedQuantity,
    required this.recommendedAmount,
    required this.currency,
    required this.confidence,
    required this.trend,
    required this.reason,
    required this.targetDays,
    this.stockoutInDays,
    this.estimatedDailySales,
    this.supplierId,
    this.supplierName,
    this.supplierLeadTimeDays = 0,
  });
  final int productId;
  final String productName;
  final double stock;
  final String baseUnit;
  final String purchaseUnit;
  final int recommendedPackages;
  final double recommendedQuantity;
  final double recommendedAmount;
  final String currency;
  final String confidence;
  final String trend;
  final String reason;
  final int targetDays;
  final int? stockoutInDays;
  final double? estimatedDailySales;
  final int? supplierId;
  final String? supplierName;
  final int supplierLeadTimeDays;

  factory StockRadarItem.fromJson(Map<String, dynamic> json) => StockRadarItem(
    productId: _integer(json['product_id']),
    productName: _string(json['product_name'], fallback: 'Produit'),
    stock: _number(json['stock']),
    baseUnit: _string(json['base_unit'], fallback: 'unité'),
    purchaseUnit: _string(json['purchase_unit'], fallback: 'unité'),
    recommendedPackages: _integer(json['recommended_packages']),
    recommendedQuantity: _number(json['recommended_quantity']),
    recommendedAmount: _number(json['recommended_amount']),
    currency: _string(json['currency'], fallback: 'XOF'),
    confidence: _string(json['confidence'], fallback: 'insufficient'),
    trend: _string(json['trend'], fallback: 'unknown'),
    reason: _string(json['reason']),
    targetDays: _integer(json['target_days']),
    stockoutInDays: json['stockout_in_days'] == null
        ? null
        : _integer(json['stockout_in_days']),
    estimatedDailySales: json['estimated_daily_sales'] == null
        ? null
        : _number(json['estimated_daily_sales']),
    supplierId: json['supplier_id'] == null
        ? null
        : _integer(json['supplier_id']),
    supplierName: json['supplier_name'] == null
        ? null
        : _string(json['supplier_name']),
    supplierLeadTimeDays: _integer(json['supplier_lead_time_days']),
  );
}

class StockMovement {
  const StockMovement({
    required this.id,
    required this.productId,
    required this.type,
    required this.quantityDelta,
    required this.unitCost,
    required this.unitPrice,
    required this.createdAt,
    this.note = '',
  });
  final int id;
  final int productId;
  final String type;
  final double quantityDelta;
  final double unitCost;
  final double unitPrice;
  final DateTime? createdAt;
  final String note;

  String get label => switch (type) {
    'in' => 'Entrée',
    'sale' => 'Vente',
    'loss' => 'Perte / casse',
    'adjustment' => 'Ajustement',
    'transfer_in' => 'Transfert reçu',
    'transfer_out' => 'Transfert envoyé',
    'transfer_return' => 'Retour de transfert',
    _ => 'Mouvement',
  };

  factory StockMovement.fromJson(Map<String, dynamic> json) => StockMovement(
    id: _integer(json['id']),
    productId: _integer(json['product']),
    type: _string(json['movement_type']),
    quantityDelta: _number(json['quantity_delta']),
    unitCost: _number(json['unit_cost']),
    unitPrice: _number(json['unit_price']),
    createdAt: DateTime.tryParse(_string(json['created_at']))?.toLocal(),
    note: _string(json['note']),
  );
}

class StockTransfer {
  const StockTransfer({
    required this.id,
    required this.sourceBusinessId,
    required this.destinationBusinessId,
    required this.sourceName,
    required this.destinationName,
    required this.status,
    required this.createdAt,
    this.note = '',
  });
  final int id;
  final int sourceBusinessId;
  final int destinationBusinessId;
  final String sourceName;
  final String destinationName;
  final String status;
  final DateTime? createdAt;
  final String note;

  String get statusLabel => switch (status) {
    'in_transit' => 'À réceptionner',
    'received' => 'Réceptionné',
    'cancelled' => 'Annulé',
    _ => status,
  };

  factory StockTransfer.fromJson(Map<String, dynamic> json) => StockTransfer(
    id: _integer(json['id']),
    sourceBusinessId: _integer(json['source_business']),
    destinationBusinessId: _integer(json['destination_business']),
    sourceName: _string(json['source_name']),
    destinationName: _string(json['destination_name']),
    status: _string(json['status']),
    createdAt: DateTime.tryParse(_string(json['created_at']))?.toLocal(),
    note: _string(json['note']),
  );
}

class StockSupplier {
  const StockSupplier({
    required this.id,
    required this.name,
    required this.phone,
    required this.leadTimeDays,
  });
  final int id;
  final String name;
  final String phone;
  final int leadTimeDays;
  factory StockSupplier.fromJson(Map<String, dynamic> json) => StockSupplier(
    id: _integer(json['id']),
    name: _string(json['name']),
    phone: _string(json['phone']),
    leadTimeDays: _integer(json['lead_time_days']),
  );
}

class StockPurchaseOrder {
  const StockPurchaseOrder({
    required this.id,
    required this.supplierName,
    required this.status,
    required this.expectedAt,
    required this.total,
    required this.lines,
  });
  final int id;
  final String supplierName;
  final String status;
  final String expectedAt;
  final double total;
  final List<Map<String, dynamic>> lines;
  String get statusLabel => switch (status) {
    'draft' => 'Brouillon',
    'ordered' => 'Commandée',
    'received' => 'Réceptionnée',
    'cancelled' => 'Annulée',
    _ => status,
  };
  factory StockPurchaseOrder.fromJson(Map<String, dynamic> json) =>
      StockPurchaseOrder(
        id: _integer(json['id']),
        supplierName: _string(json['supplier_name']),
        status: _string(json['status']),
        expectedAt: _string(json['expected_at']),
        total: _number(json['total']),
        lines: _maps(json['lines']),
      );
}

class AuditEntry {
  const AuditEntry({
    required this.id,
    required this.actor,
    required this.action,
    required this.description,
    required this.createdAt,
  });
  final int id;
  final String actor;
  final String action;
  final String description;
  final DateTime? createdAt;

  factory AuditEntry.fromJson(Map<String, dynamic> json) => AuditEntry(
    id: _integer(json['id']),
    actor: _string(json['actor']),
    action: _string(json['action']),
    description: _string(json['description']),
    createdAt: DateTime.tryParse(_string(json['created_at']))?.toLocal(),
  );
}

String _string(Object? value, {String fallback = ''}) =>
    value?.toString() ?? fallback;
int _integer(Object? value) => int.tryParse(_string(value)) ?? 0;
double _number(Object? value, {double fallback = 0}) =>
    double.tryParse(_string(value)) ?? fallback;
List<double> _numbers(Object? value) =>
    value is List ? value.map(_number).toList() : const [];
List<Map<String, dynamic>> _maps(Object? value) => value is List
    ? value
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList()
    : const [];
