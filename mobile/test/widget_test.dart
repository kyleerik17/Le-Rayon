import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:le_rayon_mobile/core/api_client.dart';
import 'package:le_rayon_mobile/core/models.dart';
import 'package:le_rayon_mobile/core/stock_controller.dart';
import 'package:le_rayon_mobile/core/stock_repository.dart';
import 'package:le_rayon_mobile/core/theme/app_theme.dart';
import 'package:le_rayon_mobile/screens/dashboard_screen.dart';
import 'package:le_rayon_mobile/screens/flow_result_screen.dart';
import 'package:le_rayon_mobile/screens/intro_flow.dart';
import 'package:le_rayon_mobile/widgets/charts.dart';
import 'package:le_rayon_mobile/widgets/stock_widgets.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  tearDown(() {
    SharedPreferencesAsyncPlatform.instance = null;
  });

  testWidgets('LE RAYON logo uses the supplied brand image', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: StockLogo())),
    );
    expect(find.byType(Image), findsOneWidget);
    expect(tester.getSize(find.byType(StockLogo)), const Size(38, 38));
  });

  test('role profiles use the reference lavender with accessible contrast', () {
    final owner = StockPalette.forRole('owner');
    final stock = StockPalette.forRole('stock');
    final manager = StockPalette.forRole('manager');
    final cashier = StockPalette.forRole('cashier');
    expect(owner.accent, StockColors.brandLavender);
    expect(stock.accent, StockColors.brandLavender);
    expect(owner.accent, stock.accent);
    expect(manager.accent, owner.accent);
    expect(cashier.accent, stock.accent);
    expect(
      _contrast(owner.accent, StockColors.white),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      _contrast(stock.accent, StockColors.white),
      greaterThanOrEqualTo(4.5),
    );
  });

  test('dashboard parses reorder radar confidence and purchase units', () {
    final dashboard = StockDashboard.fromJson({
      'product_count': 1,
      'low_stock_count': 1,
      'stock_value_estimate': '6000.00',
      'sales_revenue_30d': '0.00',
      'gross_profit_estimate_30d': '0.00',
      'sales_last_7_days': ['0', '250', '0', '500', '0', '0', '750'],
      'sales_previous_7_days': '1000.00',
      'sales_trend_percent_7d': '50.00',
      'low_stock': [],
      'recent_movements': [],
      'reorder_radar': [
        {
          'product_id': 9,
          'product_name': 'Riz',
          'stock': '6.000',
          'base_unit': 'kg',
          'purchase_unit': 'sac',
          'recommended_packages': 2,
          'recommended_quantity': '50.000',
          'recommended_amount': '30000.00',
          'currency': 'XOF',
          'confidence': 'insufficient',
          'trend': 'unknown',
          'reason': 'Historique trop court.',
          'target_days': 14,
          'stockout_in_days': null,
          'estimated_daily_sales': null,
        },
      ],
    });
    expect(dashboard.reorderRadar, hasLength(1));
    expect(dashboard.reorderRadar.single.recommendedPackages, 2);
    expect(dashboard.reorderRadar.single.confidence, 'insufficient');
    expect(dashboard.reorderRadar.single.stockoutInDays, isNull);
    expect(dashboard.salesLast7Days, [0, 250, 0, 500, 0, 0, 750]);
    expect(dashboard.salesTrendPercent7d, 50);
  });

  testWidgets('dashboard renders trend, metrics, and stock sections', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final controller = StockProController(StockRepository(ApiClient()))
      ..user = const MemberProfile(
        id: 1,
        email: 'owner@example.test',
        firstName: 'Awa',
      )
      ..business = const BusinessSpace(
        id: 1,
        name: 'Boutique test',
        currency: 'XOF',
        role: 'owner',
      )
      ..dashboard = const StockDashboard(
        productCount: 4,
        lowStockCount: 1,
        stockValue: 125000,
        revenue30d: 45000,
        grossProfit30d: 9000,
        salesLast7Days: [1000, 1500, 1200, 1800, 2000, 1700, 2200],
        salesTrendPercent7d: 12.5,
        lowStock: [],
        recentMovements: [],
      );

    await tester.pumpWidget(
      MaterialApp(
        theme: buildStockTheme(StockPalette.forRole('owner')),
        home: Scaffold(body: DashboardScreen(controller: controller)),
      ),
    );
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Ventes · 7 derniers jours'), findsOneWidget);
    expect(find.byType(TrendIndicator), findsOneWidget);
    expect(find.text('Articles suivis'), findsOneWidget);
    expect(find.text('Stock à voir'), findsOneWidget);
    expect(find.text('Distribution du stock'), findsOneWidget);
    expect(tester.takeException(), isNull);

    controller.dispose();
  });

  testWidgets('splash reveals the LE RAYON identity', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildStockTheme(StockPalette.forRole('owner')),
        home: const StockSplashScreen(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('LE RAYON'), findsOneWidget);
    expect(find.text('Ton stock, simplement.'), findsOneWidget);
    expect(find.byType(StockLogo), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('onboarding advances through all three stories and completes', (
    tester,
  ) async {
    var completed = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildStockTheme(StockPalette.forRole('owner')),
        home: StockOnboardingScreen(onComplete: () async => completed = true),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Ton stock,\nen un coup d’œil.'), findsOneWidget);
    await tester.tap(find.text('Continuer'));
    await tester.pumpAndSettle();
    expect(find.text('Chaque mouvement\nreste clair.'), findsOneWidget);

    await tester.tap(find.text('Continuer'));
    await tester.pumpAndSettle();
    expect(find.text('Anticipe les\nruptures.'), findsOneWidget);

    await tester.tap(find.text('Commencer'));
    await tester.pump();
    expect(completed, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('success result gives a clear next step', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: FlowResultScreen(
          kind: FlowResultKind.success,
          title: 'Produit ajouté',
          message: 'La référence est disponible.',
          primaryLabel: 'Voir le catalogue',
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 520));
    expect(find.text('Produit ajouté'), findsOneWidget);
    expect(find.text('Voir le catalogue'), findsOneWidget);
  });

  testWidgets('failure result explains recovery', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: FlowResultScreen(
          kind: FlowResultKind.failure,
          title: 'Connexion impossible',
          message: 'Vérifie les informations puis réessaie.',
          primaryLabel: 'Retour à la connexion',
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 520));
    expect(find.text('Connexion impossible'), findsOneWidget);
    expect(find.text('Retour à la connexion'), findsOneWidget);
    expect(find.text('Fermer'), findsOneWidget);
  });
}

double _contrast(Color foreground, Color background) {
  final first = _luminance(foreground);
  final second = _luminance(background);
  final lighter = first > second ? first : second;
  final darker = first > second ? second : first;
  return (lighter + .05) / (darker + .05);
}

double _luminance(Color color) {
  double channel(int value) {
    final normalized = value / 255;
    return normalized <= .04045
        ? normalized / 12.92
        : math.pow((normalized + .055) / 1.055, 2.4).toDouble();
  }

  return .2126 * channel((color.r * 255).round()) +
      .7152 * channel((color.g * 255).round()) +
      .0722 * channel((color.b * 255).round());
}
