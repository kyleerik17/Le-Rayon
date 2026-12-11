import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';

import '../core/models.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/design_tokens.dart';
import '../core/theme/app_animations.dart';

String formatXof(num value) =>
    '${NumberFormat.decimalPattern('fr_FR').format(value.round())} XOF';
String formatQuantity(num value) =>
    NumberFormat('#,##0.###', 'fr_FR').format(value);
String formatWhen(DateTime? value) => value == null
    ? 'Date inconnue'
    : DateFormat('d MMM · HH:mm', 'fr_FR').format(value);

class StockLogo extends StatelessWidget {
  const StockLogo({super.key, this.size = 38});
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: 'Logo LE RAYON',
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * .22),
        boxShadow: [
          BoxShadow(
            color: Theme.of(context).colorScheme.primary.withValues(alpha: .12),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Image.asset('assets/images/le_rayon_logo.png', fit: BoxFit.cover),
    ),
  );
}

class StockSectionTitle extends StatelessWidget {
  const StockSectionTitle(this.title, {super.key, this.action, this.onAction});
  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          title,
          style: const TextStyle(
            fontSize: StockTokens.fontSize17,
            fontWeight: StockTokens.weight800,
            letterSpacing: StockTokens.letterSpacingNegative03,
          ),
        ),
      ),
      if (action != null)
        TextButton(
          onPressed: onAction,
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: StockTokens.space8),
          ),
          child: Text(
            action!,
            style: TextStyle(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: StockTokens.weight700,
            ),
          ),
        ),
    ],
  );
}

class StockMetricCard extends StatelessWidget {
  const StockMetricCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.caption,
    this.backgroundColor,
  });
  final String label;
  final String value;
  final IconData icon;
  final String? caption;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return Container(
      padding: const EdgeInsets.all(StockTokens.space16),
      decoration: BoxDecoration(
        color: backgroundColor ?? StockColors.white,
        borderRadius: BorderRadius.circular(StockTokens.radius18),
        border: Border.all(color: StockColors.line),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: StockTokens.iconSize17, color: accent),
              const SizedBox(width: StockTokens.space8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: StockColors.muted,
                    fontSize: StockTokens.fontSize11,
                    fontWeight: StockTokens.weight600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: StockTokens.space12),
          FittedBox(
            alignment: Alignment.centerLeft,
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: const TextStyle(
                fontSize: StockTokens.fontSize21,
                fontWeight: StockTokens.weight800,
                letterSpacing: StockTokens.letterSpacingNegative07,
              ),
            ),
          ),
          if (caption != null) ...[
            const SizedBox(height: StockTokens.space4),
            Text(
              caption!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: StockColors.muted,
                fontSize: StockTokens.fontSize10,
              ),
            ),
          ],
        ],
      ),
    ).animateCard();
  }
}

class StockProductTile extends StatelessWidget {
  const StockProductTile({super.key, required this.product, this.onTap});
  final StockProduct product;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(StockTokens.radius20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(StockTokens.space16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: StockTokens.iconSize40,
                    height: StockTokens.iconSize40,
                    decoration: BoxDecoration(
                      color: product.isLow
                          ? accent.withValues(alpha: StockTokens.opacity16)
                          : StockColors.cardMuted,
                      borderRadius: BorderRadius.circular(StockTokens.radius14),
                    ),
                    child: Icon(
                      Icons.inventory_2_outlined,
                      color: product.isLow ? accent : StockColors.inkSoft,
                      size: StockTokens.iconSize19,
                    ),
                  ),
                  const SizedBox(width: StockTokens.space12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          product.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: StockTokens.weight700,
                            fontSize: StockTokens.fontSize14,
                          ),
                        ),
                        const SizedBox(height: StockTokens.space4),
                        Text(
                          product.sku.isEmpty
                              ? (product.category.isEmpty
                                    ? 'Sans référence'
                                    : product.category)
                              : product.sku,
                          style: const TextStyle(
                            color: StockColors.muted,
                            fontSize: StockTokens.fontSize11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (product.isLow)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: StockTokens.space8,
                        vertical: StockTokens.space4,
                      ),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: StockTokens.opacity15),
                        borderRadius: BorderRadius.circular(
                          StockTokens.radius99,
                        ),
                      ),
                      child: Text(
                        'Stock bas',
                        style: TextStyle(
                          color: StockColors.ink,
                          fontSize: StockTokens.fontSize10,
                          fontWeight: StockTokens.weight700,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: StockTokens.space16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'EN STOCK',
                          style: TextStyle(
                            color: StockColors.muted,
                            fontSize: StockTokens.fontSize10,
                            fontWeight: StockTokens.weight700,
                            letterSpacing: StockTokens.letterSpacing08,
                          ),
                        ),
                        const SizedBox(height: StockTokens.space4),
                        Text(
                          '${formatQuantity(product.stock)} ${product.baseUnit}',
                          style: const TextStyle(
                            fontSize: StockTokens.fontSize17,
                            fontWeight: StockTokens.weight800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text(
                        'PRIX DE VENTE',
                        style: TextStyle(
                          color: StockColors.muted,
                          fontSize: StockTokens.fontSize10,
                          fontWeight: StockTokens.weight700,
                          letterSpacing: StockTokens.letterSpacing04,
                        ),
                      ),
                      const SizedBox(height: StockTokens.space4),
                      Text(
                        formatXof(product.salePrice),
                        style: const TextStyle(
                          fontWeight: StockTokens.weight700,
                          fontSize: StockTokens.fontSize12,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: StockTokens.space12),
              ClipRRect(
                borderRadius: BorderRadius.circular(StockTokens.radius99),
                child: LinearProgressIndicator(
                  value: _stockProgress(product),
                  minHeight: StockTokens.space8,
                  backgroundColor: StockColors.cardMuted,
                  color: _getStockColor(product),
                ),
              ),
              const SizedBox(height: StockTokens.space4),
              Text(
                'Seuil ${formatQuantity(product.reorderLevel)} ${product.baseUnit}',
                style: const TextStyle(
                  color: StockColors.muted,
                  fontSize: StockTokens.fontSize10,
                ),
              ),
            ],
          ),
        ),
      ),
    ).animateListItem();
  }

  Color _getStockColor(StockProduct product) {
    if (product.stock <= product.reorderLevel) {
      return StockColors.error;
    } else if (product.stock <= product.reorderLevel * 1.5) {
      return StockColors.warning;
    } else if (product.stock <= product.reorderLevel * 2) {
      return StockColors.cardPeach;
    }
    return StockColors.success;
  }

  double _stockProgress(StockProduct p) {
    final threshold = p.reorderLevel <= 0 ? 1.0 : p.reorderLevel * 2;
    return (p.stock / threshold).clamp(0, 1).toDouble();
  }
}

class MovementTile extends StatelessWidget {
  const MovementTile({
    super.key,
    required this.movement,
    required this.productName,
    required this.unit,
  });
  final StockMovement movement;
  final String productName;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final up = movement.quantityDelta > 0;
    final accent = Theme.of(context).colorScheme.primary;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: StockTokens.space12),
      child: Row(
        children: [
          Container(
            width: StockTokens.iconSize38,
            height: StockTokens.iconSize38,
            decoration: BoxDecoration(
              color: up
                  ? StockColors.cardMuted
                  : accent.withValues(alpha: StockTokens.opacity16),
              borderRadius: BorderRadius.circular(StockTokens.radius12),
            ),
            child: Icon(
              up ? Icons.south_west_rounded : Icons.north_east_rounded,
              color: up ? StockColors.inkSoft : accent,
              size: StockTokens.iconSize18,
            ),
          ),
          const SizedBox(width: StockTokens.space12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  productName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: StockTokens.weight700,
                    fontSize: StockTokens.fontSize13,
                  ),
                ),
                const SizedBox(height: StockTokens.space4),
                Text(
                  '${movement.label} · ${formatWhen(movement.createdAt)}',
                  style: const TextStyle(
                    color: StockColors.muted,
                    fontSize: StockTokens.fontSize10,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '${up ? '+' : ''}${formatQuantity(movement.quantityDelta)} $unit',
            style: TextStyle(
              fontSize: StockTokens.fontSize12,
              fontWeight: StockTokens.weight700,
              color: up ? StockColors.ink : accent,
            ),
          ),
        ],
      ),
    ).animateListItem();
  }
}

class StockEmptyState extends StatelessWidget {
  const StockEmptyState({
    super.key,
    required this.title,
    required this.message,
    this.icon = Icons.inventory_2_outlined,
  });
  final String title;
  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(
      vertical: StockTokens.space40,
      horizontal: StockTokens.space24,
    ),
    child: Column(
      children: [
        Container(
          width: StockTokens.iconSize54,
          height: StockTokens.iconSize54,
          decoration: BoxDecoration(
            color: Theme.of(
              context,
            ).colorScheme.primary.withValues(alpha: StockTokens.opacity15),
            borderRadius: BorderRadius.circular(StockTokens.radius18),
          ),
          child: Icon(icon, color: StockColors.ink),
        ).animateBounce(),
        const SizedBox(height: StockTokens.space12),
        Text(
          title,
          style: const TextStyle(
            fontWeight: StockTokens.weight800,
            fontSize: StockTokens.fontSize15,
          ),
          textAlign: TextAlign.center,
        ).animateFadeIn(delay: const Duration(milliseconds: 100)),
        const SizedBox(height: StockTokens.space8),
        Text(
          message,
          style: const TextStyle(
            color: StockColors.muted,
            fontSize: StockTokens.fontSize12,
          ),
          textAlign: TextAlign.center,
        ).animateFadeIn(delay: const Duration(milliseconds: 150)),
      ],
    ),
  );
}

class StockLoadingScreen extends StatelessWidget {
  const StockLoadingScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const StockLogo(size: StockTokens.iconSize52),
            const SizedBox(height: StockTokens.space20),
            CircularProgressIndicator(
              color: Theme.of(context).colorScheme.primary,
              strokeWidth: 3,
            ).animate().fadeIn(duration: StockTokens.durationNormal),
            const SizedBox(height: StockTokens.space12),
            const Text(
              'LE RAYON',
              style: TextStyle(
                color: StockColors.muted,
                fontWeight: StockTokens.weight600,
              ),
            ).animateFadeIn(delay: const Duration(milliseconds: 100)),
          ],
        ),
      ),
    ),
  );
}
