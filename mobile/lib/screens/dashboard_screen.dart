import 'package:flutter/material.dart';

import '../core/models.dart';
import '../core/stock_controller.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/design_tokens.dart';
import '../core/theme/app_animations.dart';
import '../widgets/stock_widgets.dart';
import '../widgets/stock_components.dart';
import '../widgets/charts.dart';
import '../widgets/routing.dart';
import 'product_detail_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.controller});
  final StockProController controller;

  @override
  Widget build(BuildContext context) {
    final user = controller.user;
    final business = controller.business;
    final data = controller.dashboard;
    final accent = Theme.of(context).colorScheme.primary;
    final productNames = {
      for (final product in controller.products) product.id: product,
    };
    final isLoading = data == null;

    return RefreshIndicator(
      color: accent,
      onRefresh: controller.refreshCurrent,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          StockTokens.space20,
          StockTokens.space12,
          StockTokens.space20,
          StockTokens.space116,
        ),
        children: [
          Row(
            children: [
              const StockLogo(),
              const SizedBox(width: StockTokens.space12),
              const Text(
                'LE RAYON',
                style: TextStyle(
                  fontWeight: StockTokens.weight900,
                  fontSize: StockTokens.fontSize17,
                  letterSpacing: StockTokens.letterSpacingNegative05,
                ),
              ),
              const Spacer(),
              if (business != null)
                PopupMenuButton<BusinessSpace>(
                  tooltip: 'Changer de boutique',
                  onSelected: controller.selectBusiness,
                  itemBuilder: (context) => controller.businesses
                      .map(
                        (item) =>
                            PopupMenuItem(value: item, child: Text(item.name)),
                      )
                      .toList(),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: StockTokens.space12,
                      vertical: StockTokens.space8,
                    ),
                    decoration: BoxDecoration(
                      color: StockColors.white,
                      border: Border.all(color: StockColors.line),
                      borderRadius: BorderRadius.circular(StockTokens.radius30),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.storefront_outlined,
                          size: StockTokens.iconSize15,
                        ),
                        const SizedBox(width: StockTokens.space8),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 110),
                          child: Text(
                            business.name,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: StockTokens.fontSize11,
                              fontWeight: StockTokens.weight700,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.expand_more_rounded,
                          size: StockTokens.iconSize16,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ).animateFadeIn(),
          const SizedBox(height: StockTokens.space28),
          Text(
            'Bonjour ${user?.firstName.isNotEmpty == true ? user!.firstName : 'à toi'}',
            style: const TextStyle(
              color: StockColors.muted,
              fontSize: StockTokens.fontSize13,
              fontWeight: StockTokens.weight600,
            ),
          ).animateFadeIn(delay: const Duration(milliseconds: 50)),
          const SizedBox(height: StockTokens.space4),
          const Text(
            'Ton stock, en un coup d’œil.',
            style: TextStyle(
              fontSize: StockTokens.fontSize25,
              fontWeight: StockTokens.weight900,
              height: StockTokens.lineHeight11,
              letterSpacing: StockTokens.letterSpacingNegative08,
            ),
          ).animateFadeIn(delay: const Duration(milliseconds: 100)),
          const SizedBox(height: StockTokens.space20),
          isLoading
              ? _DashboardSkeletonCard(accent: accent)
              : _OverviewCard(
                  data: data,
                  business: business?.name ?? '',
                  pendingSales: controller.pendingSales,
                ).animateCard(delay: const Duration(milliseconds: 150)),
          const SizedBox(height: StockTokens.space12),
          if (data != null)
            Container(
              height: 120,
              padding: const EdgeInsets.all(StockTokens.space16),
              decoration: BoxDecoration(
                color: StockColors.white,
                borderRadius: BorderRadius.circular(StockTokens.radius20),
                border: Border.all(color: StockColors.line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text(
                        'Ventes · 7 derniers jours',
                        style: TextStyle(
                          fontSize: StockTokens.fontSize13,
                          fontWeight: StockTokens.weight700,
                        ),
                      ),
                      const Spacer(),
                      if (data.salesTrendPercent7d != null)
                        TrendIndicator(
                          percentage: data.salesTrendPercent7d!,
                          isPositive: data.salesTrendPercent7d! >= 0,
                        )
                      else
                        const Text(
                          'Pas encore de comparaison',
                          style: TextStyle(
                            color: StockColors.muted,
                            fontSize: StockTokens.fontSize10,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: StockTokens.space12),
                  Expanded(
                    child: data.salesLast7Days.any((amount) => amount > 0)
                        ? RevenueChart(
                            data: data.salesLast7Days,
                            accent: accent,
                          )
                        : const Center(
                            child: Text(
                              'Les ventes enregistrées apparaîtront ici.',
                              style: TextStyle(
                                color: StockColors.muted,
                                fontSize: StockTokens.fontSize11,
                              ),
                            ),
                          ),
                  ),
                ],
              ),
            ).animateCard(delay: const Duration(milliseconds: 200)),
          const SizedBox(height: StockTokens.space12),
          Row(
            children: [
              Expanded(
                child: isLoading
                    ? _MetricSkeleton()
                    : StockMetricCard(
                        label: 'Articles suivis',
                        value: '${data.productCount}',
                        icon: Icons.inventory_2_outlined,
                        caption: 'dans ce point de vente',
                        backgroundColor: StockColors.cardPink,
                      ).animateCard(delay: const Duration(milliseconds: 250)),
              ),
              const SizedBox(width: StockTokens.space12),
              Expanded(
                child: isLoading
                    ? _MetricSkeleton()
                    : StockMetricCard(
                        label: 'Stock à voir',
                        value: '${data.lowStockCount}',
                        icon: Icons.notifications_active_outlined,
                        caption: 'au seuil ou dessous',
                        backgroundColor: StockColors.cardLavender,
                      ).animateCard(delay: const Duration(milliseconds: 300)),
              ),
            ],
          ),
          const SizedBox(height: StockTokens.space24),
          if (data != null)
            Container(
              padding: const EdgeInsets.all(StockTokens.space16),
              decoration: BoxDecoration(
                color: StockColors.white,
                borderRadius: BorderRadius.circular(StockTokens.radius20),
                border: Border.all(color: StockColors.line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Distribution du stock',
                    style: TextStyle(
                      fontSize: StockTokens.fontSize15,
                      fontWeight: StockTokens.weight800,
                    ),
                  ),
                  const SizedBox(height: StockTokens.space16),
                  SizedBox(
                    height: 180,
                    child: StockDistributionChart(
                      healthy: data.productCount - data.lowStockCount,
                      low: data.lowStockCount,
                      critical: 0,
                    ),
                  ),
                  const SizedBox(height: StockTokens.space12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _LegendItem(color: StockColors.success, label: 'Bon'),
                      const SizedBox(width: StockTokens.space16),
                      _LegendItem(color: StockColors.warning, label: 'Bas'),
                      const SizedBox(width: StockTokens.space16),
                      _LegendItem(color: StockColors.error, label: 'Critique'),
                    ],
                  ),
                ],
              ),
            ).animateCard(delay: const Duration(milliseconds: 350)),
          const SizedBox(height: StockTokens.space24),
          if (data != null && data.reorderRadar.isNotEmpty) ...[
            StockSectionTitle(
              'Radar anti-rupture',
              action: 'Voir le stock',
              onAction: () => controller.selectTab(1),
            ),
            const SizedBox(height: StockTokens.space8),
            ...data.reorderRadar
                .take(4)
                .map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: StockTokens.space8),
                    child: _RadarTile(
                      item: item,
                      onCreateOrder: controller.canManageStock
                          ? () => _createSuggestedOrder(context, item)
                          : null,
                    ),
                  ),
                ),
            const SizedBox(height: StockTokens.space16),
          ],
          StockSectionTitle(
            'À réapprovisionner',
            action: 'Voir le stock',
            onAction: () => controller.selectTab(1),
          ).animateFadeIn(delay: const Duration(milliseconds: 300)),
          const SizedBox(height: StockTokens.space8),
          if (isLoading)
            ...List.generate(
              3,
              (index) => Padding(
                padding: const EdgeInsets.only(bottom: StockTokens.space8),
                child: StockSkeletonCard(),
              ).animateListItem(delay: Duration(milliseconds: 100 * index)),
            )
          else if (data.lowStock.isNotEmpty)
            ...data.lowStock
                .take(3)
                .toList()
                .asMap()
                .entries
                .map(
                  (entry) =>
                      Padding(
                        padding: const EdgeInsets.only(
                          bottom: StockTokens.space8,
                        ),
                        child: StockProductTile(
                          product: entry.value,
                          onTap: () => _openProduct(context, entry.value),
                        ),
                      ).animateListItem(
                        delay: Duration(milliseconds: 50 * entry.key),
                      ),
                )
          else
            const Card(
              child: StockEmptyState(
                title: 'Tout est au-dessus des seuils',
                message:
                    'Quand un article approche de son seuil, il apparaîtra ici.',
                icon: Icons.check_circle_outline_rounded,
              ),
            ),
          const SizedBox(height: StockTokens.space20),
          StockSectionTitle(
            'Mouvements récents',
            action: 'Tout voir',
            onAction: () async {
              controller.selectTab(2);
              await controller.loadActivity();
            },
          ).animateFadeIn(delay: const Duration(milliseconds: 350)),
          const SizedBox(height: StockTokens.space4),
          if (isLoading)
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: StockTokens.space16,
                  vertical: StockTokens.space16,
                ),
                child: Column(
                  children: List.generate(
                    4,
                    (index) => _MovementSkeleton().animateListItem(
                      delay: Duration(milliseconds: 50 * index),
                    ),
                  ),
                ),
              ),
            )
          else if (controller.movements.isEmpty)
            const Card(
              child: StockEmptyState(
                title: 'Pas encore de mouvement',
                message:
                    'Les entrées et ventes enregistrées s’afficheront ici.',
                icon: Icons.swap_vert_rounded,
              ),
            )
          else
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: StockTokens.space16,
                ),
                child: Column(
                  children: [
                    for (final movement in controller.movements.take(4)) ...[
                      MovementTile(
                        movement: movement,
                        productName:
                            productNames[movement.productId]?.name ?? 'Article',
                        unit:
                            productNames[movement.productId]?.baseUnit ??
                            'unité',
                      ),
                      if (movement != controller.movements.take(4).last)
                        const Divider(height: 1),
                    ],
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _openProduct(BuildContext context, StockProduct product) =>
      Navigator.of(context).push(
        stockSlideRoute<void>(
          child: ProductDetailScreen(controller: controller, product: product),
        ),
      );

  Future<void> _createSuggestedOrder(
    BuildContext context,
    StockRadarItem item,
  ) async {
    if (!controller.canManageStock) return;
    if (controller.suppliers.isEmpty) await controller.loadPurchasingData();
    if (!context.mounted) return;
    if (controller.suppliers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ajoute d’abord un fournisseur dans Mon espace.'),
        ),
      );
      return;
    }
    final selected = await showDialog<StockSupplier>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Choisir le fournisseur'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Brouillon pour ${item.productName} · ${item.recommendedPackages} colis',
            ),
            const SizedBox(height: 12),
            ...controller.suppliers.map(
              (supplier) => ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(supplier.name),
                subtitle: Text('Délai annoncé : ${supplier.leadTimeDays} j'),
                onTap: () => Navigator.pop(dialogContext, supplier),
              ),
            ),
          ],
        ),
      ),
    );
    if (selected == null || !context.mounted) return;
    try {
      await controller.createSuggestedOrder(item, selected.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Brouillon créé dans Mon espace.')),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Commande non créée : $error')));
      }
    }
  }
}

class _RadarTile extends StatelessWidget {
  const _RadarTile({required this.item, required this.onCreateOrder});
  final StockRadarItem item;
  final VoidCallback? onCreateOrder;

  @override
  Widget build(BuildContext context) {
    final color = item.stockoutInDays == 0
        ? StockColors.error
        : StockColors.warning;
    final urgency = item.stockoutInDays == null
        ? 'Prévision indisponible'
        : item.stockoutInDays == 0
        ? 'Stock épuisé selon le solde'
        : 'Risque de rupture sous ${item.stockoutInDays} j';
    return Container(
      padding: const EdgeInsets.all(StockTokens.space16),
      decoration: BoxDecoration(
        color: item.stockoutInDays == 0
            ? StockColors.cardPink
            : StockColors.cardPeach,
        borderRadius: BorderRadius.circular(StockTokens.radius18),
        border: Border.all(color: StockColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item.productName,
                  style: const TextStyle(fontWeight: StockTokens.weight800),
                ),
              ),
              Text(
                urgency,
                style: TextStyle(
                  color: color,
                  fontSize: StockTokens.fontSize11,
                  fontWeight: StockTokens.weight700,
                ),
              ),
            ],
          ),
          const SizedBox(height: StockTokens.space8),
          Text(
            item.reason,
            style: const TextStyle(
              color: StockColors.muted,
              fontSize: StockTokens.fontSize11,
            ),
          ),
          const SizedBox(height: StockTokens.space8),
          Text(
            'Commander : ${item.recommendedPackages} ${item.purchaseUnit} · ${item.recommendedQuantity} ${item.baseUnit}',
            style: const TextStyle(
              fontSize: StockTokens.fontSize12,
              fontWeight: StockTokens.weight700,
            ),
          ),
          Text(
            'Couverture visée : ${item.targetDays} jours · ${item.confidence == 'insufficient'
                ? 'fiabilité faible'
                : item.confidence == 'high'
                ? 'fiabilité élevée'
                : 'fiabilité moyenne'}',
            style: const TextStyle(
              color: StockColors.muted,
              fontSize: StockTokens.fontSize10,
            ),
          ),
          if (onCreateOrder != null)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: onCreateOrder,
                icon: const Icon(Icons.shopping_cart_outlined, size: 17),
                label: const Text('Créer un brouillon'),
              ),
            ),
        ],
      ),
    );
  }
}

class _DashboardSkeletonCard extends StatelessWidget {
  const _DashboardSkeletonCard({required this.accent});
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(StockTokens.space20),
      decoration: BoxDecoration(
        color: StockColors.cardPink,
        borderRadius: BorderRadius.circular(StockTokens.radius22),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [StockColors.cardPink, StockColors.cardPeach],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              StockSkeleton(
                child: Container(width: 100, height: StockTokens.fontSize12),
              ),
              const Spacer(),
              StockSkeleton(
                child: Container(width: 80, height: StockTokens.fontSize10),
              ),
            ],
          ),
          const SizedBox(height: StockTokens.space20),
          StockSkeleton(
            child: Container(width: 150, height: StockTokens.fontSize30),
          ),
          const SizedBox(height: StockTokens.space16),
          StockSkeleton(child: Container(height: 1, width: double.infinity)),
          const SizedBox(height: StockTokens.space12),
          Row(
            children: [
              StockSkeleton(
                child: Container(width: 120, height: StockTokens.fontSize11),
              ),
              const Spacer(),
              StockSkeleton(
                child: Container(width: 60, height: StockTokens.fontSize13),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetricSkeleton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(StockTokens.space16),
      decoration: BoxDecoration(
        color: StockColors.white,
        borderRadius: BorderRadius.circular(StockTokens.radius18),
        border: Border.all(color: StockColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              StockSkeleton(
                child: const SizedBox(
                  width: StockTokens.iconSize17,
                  height: StockTokens.iconSize17,
                ),
              ),
              const SizedBox(width: StockTokens.space8),
              StockSkeleton(
                child: Container(width: 80, height: StockTokens.fontSize11),
              ),
            ],
          ),
          const SizedBox(height: StockTokens.space12),
          StockSkeleton(
            child: Container(width: 60, height: StockTokens.fontSize21),
          ),
        ],
      ),
    );
  }
}

class _MovementSkeleton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: StockTokens.space12),
      child: Row(
        children: [
          StockSkeleton(
            child: const SizedBox(
              width: StockTokens.iconSize38,
              height: StockTokens.iconSize38,
            ),
          ),
          const SizedBox(width: StockTokens.space12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                StockSkeleton(
                  child: Container(width: 100, height: StockTokens.fontSize13),
                ),
                const SizedBox(height: StockTokens.space4),
                StockSkeleton(
                  child: Container(width: 80, height: StockTokens.fontSize10),
                ),
              ],
            ),
          ),
          StockSkeleton(
            child: Container(width: 40, height: StockTokens.fontSize12),
          ),
        ],
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: StockTokens.space12,
          height: StockTokens.space12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(StockTokens.radius4),
          ),
        ),
        const SizedBox(width: StockTokens.space8),
        Text(
          label,
          style: const TextStyle(
            fontSize: StockTokens.fontSize12,
            fontWeight: StockTokens.weight600,
          ),
        ),
      ],
    );
  }
}

class _OverviewCard extends StatelessWidget {
  const _OverviewCard({
    required this.data,
    required this.business,
    required this.pendingSales,
  });
  final StockDashboard? data;
  final String business;
  final int pendingSales;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(19),
    decoration: BoxDecoration(
      color: StockColors.cardPink,
      borderRadius: BorderRadius.circular(22),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [StockColors.cardPink, StockColors.cardPeach],
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                business,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: StockColors.inkSoft,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Icon(Icons.circle, size: 8, color: StockColors.error),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                pendingSales > 0
                    ? '$pendingSales vente${pendingSales > 1 ? 's' : ''} en attente'
                    : 'ESPACE ACTIF',
                textAlign: TextAlign.end,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: StockColors.inkSoft,
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  letterSpacing: .4,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 19),
        const Text(
          'Ventes · 30 derniers jours',
          style: TextStyle(color: StockColors.inkSoft, fontSize: 12),
        ),
        const SizedBox(height: 4),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              formatXof(data?.revenue30d ?? 0).replaceAll(' XOF', ''),
              style: const TextStyle(
                color: StockColors.ink,
                fontSize: 30,
                height: 1.1,
                fontWeight: FontWeight.w900,
                letterSpacing: -1.1,
              ),
            ),
            const SizedBox(width: 8),
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                'XOF',
                style: TextStyle(
                  color: StockColors.inkSoft,
                  fontWeight: FontWeight.w800,
                  fontSize: 11,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Container(height: 1, color: StockColors.ink.withValues(alpha: .12)),
        const SizedBox(height: 12),
        Row(
          children: [
            Icon(
              Icons.trending_up_rounded,
              color: StockColors.success,
              size: 17,
            ),
            const SizedBox(width: 6),
            const Text(
              'Marge brute estimée',
              style: TextStyle(color: StockColors.inkSoft, fontSize: 11),
            ),
            const Spacer(),
            Text(
              formatXof(data?.grossProfit30d ?? 0),
              style: TextStyle(
                color: StockColors.ink,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ],
    ),
  );
}
