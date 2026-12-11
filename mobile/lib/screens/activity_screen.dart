import 'package:flutter/material.dart';

import '../core/stock_controller.dart';
import '../core/theme/app_theme.dart';
import '../widgets/stock_widgets.dart';

class ActivityScreen extends StatefulWidget {
  const ActivityScreen({super.key, required this.controller});
  final StockProController controller;
  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  String _filter = 'Tout';
  @override
  Widget build(BuildContext context) {
    final items = widget.controller.movements;
    final products = {
      for (final product in widget.controller.products) product.id: product,
    };
    final accent = Theme.of(context).colorScheme.primary;
    return RefreshIndicator(
      color: accent,
      onRefresh: () => widget.controller.loadActivity(type: _typeFor(_filter)),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 116),
        children: [
          const Text(
            'Activité',
            style: TextStyle(
              fontSize: 26,
              height: 1.1,
              fontWeight: FontWeight.w900,
              letterSpacing: -.8,
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'Chaque entrée, vente et ajustement au même endroit.',
            style: TextStyle(color: StockColors.muted, fontSize: 12),
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 7,
            children: ['Tout', 'Ventes', 'Entrées', 'Pertes']
                .map(
                  (filter) => ChoiceChip(
                    label: Text(filter),
                    selected: _filter == filter,
                    onSelected: (_) {
                      setState(() => _filter = filter);
                      widget.controller.loadActivity(
                        type: filter == 'Tout' ? null : _typeFor(filter),
                      );
                    },
                    selectedColor: accent.withValues(alpha: .2),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 13),
          if (items.isEmpty)
            const Card(
              child: StockEmptyState(
                title: 'Rien à afficher pour ce filtre',
                message:
                    'Les opérations apparaitront dès qu’un mouvement sera enregistré.',
                icon: Icons.swap_vert_rounded,
              ),
            )
          else
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Column(
                  children: [
                    for (var index = 0; index < items.length; index++) ...[
                      MovementTile(
                        movement: items[index],
                        productName:
                            products[items[index].productId]?.name ?? 'Article',
                        unit:
                            products[items[index].productId]?.baseUnit ??
                            'unité',
                      ),
                      if (index != items.length - 1) const Divider(height: 1),
                    ],
                  ],
                ),
              ),
            ),
          const SizedBox(height: 15),
          if (widget.controller.dashboard != null)
            Row(
              children: [
                Expanded(
                  child: StockMetricCard(
                    label: 'Ventes · 30 jours',
                    value: formatXof(widget.controller.dashboard!.revenue30d),
                    icon: Icons.point_of_sale_outlined,
                    backgroundColor: StockColors.cardPink,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: StockMetricCard(
                    label: 'Marge estimée',
                    value: formatXof(
                      widget.controller.dashboard!.grossProfit30d,
                    ),
                    icon: Icons.show_chart_rounded,
                    backgroundColor: StockColors.cardLavender,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  String? _typeFor(String filter) => switch (filter) {
    'Ventes' => 'sale',
    'Entrées' => 'in',
    'Pertes' => 'loss',
    _ => null,
  };
}
