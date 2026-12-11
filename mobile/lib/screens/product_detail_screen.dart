import 'package:flutter/material.dart';

import '../core/models.dart';
import '../core/stock_controller.dart';
import '../core/theme/app_theme.dart';
import '../widgets/stock_widgets.dart';
import 'movement_sheet.dart';

class ProductDetailScreen extends StatelessWidget {
  const ProductDetailScreen({
    super.key,
    required this.controller,
    required this.product,
  });
  final StockProController controller;
  final StockProduct product;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Détail du produit',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 5, 20, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: StockColors.ink,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: const Icon(
                    Icons.inventory_2_outlined,
                    color: StockColors.ink,
                  ),
                ),
                const SizedBox(height: 17),
                Text(
                  product.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -.7,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  product.sku.isEmpty ? product.category : product.sku,
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
                const SizedBox(height: 21),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      formatQuantity(product.stock),
                      style: TextStyle(
                        color: accent,
                        fontSize: 35,
                        fontWeight: FontWeight.w900,
                        height: 1,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 3),
                      child: Text(
                        product.baseUnit,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  product.isLow
                      ? 'Sous le seuil · ${formatQuantity(product.reorderLevel)} ${product.baseUnit}'
                      : 'Seuil d’alerte · ${formatQuantity(product.reorderLevel)} ${product.baseUnit}',
                  style: const TextStyle(color: Colors.white70, fontSize: 11),
                ),
              ],
            ),
          ),
          const SizedBox(height: 15),
          Row(
            children: [
              Expanded(
                child: StockMetricCard(
                  label: 'Coût achat',
                  value: formatXof(product.purchasePrice),
                  icon: Icons.shopping_bag_outlined,
                  caption: 'par ${product.purchaseUnit}',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StockMetricCard(
                  label: 'Prix vente',
                  value: formatXof(product.salePrice),
                  icon: Icons.sell_outlined,
                  caption: 'par ${product.baseUnit}',
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Conversion des unités',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '1 ${product.purchaseUnit}',
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                      const Icon(Icons.arrow_forward_rounded, size: 17),
                      const SizedBox(width: 8),
                      Text(
                        '${formatQuantity(product.unitsPerPurchase)} ${product.baseUnit}',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: accent,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: () =>
                showMovementSheet(context, controller, initialProduct: product),
            icon: const Icon(Icons.add_rounded),
            label: const Text(
              'Enregistrer un mouvement',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(height: 9),
          const Text(
            'Les mouvements restent conservés dans le journal et ne sont pas remplacés par une nouvelle valeur de prix.',
            style: TextStyle(color: StockColors.muted, fontSize: 11),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
