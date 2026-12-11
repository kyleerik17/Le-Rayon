import 'dart:async';

import 'package:flutter/material.dart';

import '../core/models.dart';
import '../core/stock_controller.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/design_tokens.dart';
import '../core/theme/app_animations.dart';
import '../widgets/stock_widgets.dart';
import '../widgets/stock_components.dart';
import '../widgets/routing.dart';
import 'flow_result_screen.dart';
import 'product_detail_screen.dart';

class ProductScreen extends StatefulWidget {
  const ProductScreen({super.key, required this.controller});
  final StockProController controller;
  @override
  State<ProductScreen> createState() => _ProductScreenState();
}

class _ProductScreenState extends State<ProductScreen> {
  final _search = TextEditingController();
  String _category = 'Tout';
  Timer? _searchTimer;
  bool _isLoading = false;

  @override
  void dispose() {
    _searchTimer?.cancel();
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final products = widget.controller.products;
    final categories = [
      'Tout',
      ...products
          .map((p) => p.category)
          .where((item) => item.isNotEmpty)
          .toSet(),
    ];
    final visible = _category == 'Tout'
        ? products
        : products.where((item) => item.category == _category).toList();
    final accent = Theme.of(context).colorScheme.primary;
    return RefreshIndicator(
      color: accent,
      onRefresh: () async {
        setState(() => _isLoading = true);
        await widget.controller.loadProducts(query: _search.text);
        setState(() => _isLoading = false);
      },
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          StockTokens.space20,
          StockTokens.space16,
          StockTokens.space20,
          StockTokens.space116,
        ),
        children: [
          const Text(
            'Catalogue',
            style: TextStyle(
              fontSize: StockTokens.fontSize26,
              height: StockTokens.lineHeight11,
              fontWeight: StockTokens.weight900,
              letterSpacing: StockTokens.letterSpacingNegative08,
            ),
          ).animateFadeIn(),
          const SizedBox(height: StockTokens.space4),
          Text(
            '${products.length} référence${products.length == 1 ? '' : 's'} · ${widget.controller.business?.name ?? ''}',
            style: const TextStyle(
              color: StockColors.muted,
              fontSize: StockTokens.fontSize12,
            ),
          ).animateFadeIn(delay: const Duration(milliseconds: 50)),
          const SizedBox(height: StockTokens.space16),
          StockTextField(
            controller: _search,
            label: 'Chercher un produit ou un code',
            prefixIcon: Icons.search_rounded,
            onChanged: (value) {
              setState(() {});
              _searchTimer?.cancel();
              _searchTimer = Timer(const Duration(milliseconds: 300), () {
                if (mounted) widget.controller.loadProducts(query: value);
              });
            },
          ).animateFadeIn(delay: const Duration(milliseconds: 100)),
          if (categories.length > 1) ...[
            const SizedBox(height: StockTokens.space12),
            SizedBox(
              height: StockTokens.space40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: categories.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(width: StockTokens.space8),
                itemBuilder: (context, index) {
                  final category = categories[index];
                  return ChoiceChip(
                    label: Text(category),
                    selected: _category == category,
                    onSelected: (_) => setState(() => _category = category),
                    selectedColor: accent.withValues(
                      alpha: StockTokens.opacity22,
                    ),
                    side: BorderSide(
                      color: _category == category ? accent : StockColors.line,
                    ),
                  );
                },
              ),
            ).animateFadeIn(delay: const Duration(milliseconds: 150)),
          ],
          const SizedBox(height: StockTokens.space16),
          if (_isLoading)
            ...List.generate(
              5,
              (index) => Padding(
                padding: const EdgeInsets.only(bottom: StockTokens.space8),
                child: StockSkeletonCard(),
              ).animateListItem(delay: Duration(milliseconds: 50 * index)),
            )
          else if (visible.isEmpty)
            Card(
              child: StockEmptyState(
                title: products.isEmpty
                    ? 'Aucun article pour le moment'
                    : 'Rien ne correspond à cette recherche',
                message: products.isEmpty
                    ? 'Ajoute les références de ta boutique pour commencer.'
                    : 'Essaie un autre nom ou une autre référence.',
                icon: Icons.inventory_2_outlined,
              ),
            )
          else
            ...visible.toList().asMap().entries.map(
              (entry) => Padding(
                padding: const EdgeInsets.only(bottom: StockTokens.space8),
                child: StockProductTile(
                  product: entry.value,
                  onTap: () => _openProduct(entry.value),
                ),
              ).animateListItem(delay: Duration(milliseconds: 50 * entry.key)),
            ),
          if (widget.controller.canManageStock) ...[
            const SizedBox(height: StockTokens.space4),
            OutlinedButton.icon(
              onPressed: () => _openCreateProduct(context),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Ajouter une référence'),
            ),
          ],
        ],
      ),
    );
  }

  void _openProduct(StockProduct product) => Navigator.of(context).push(
    stockSlideRoute<void>(
      child: ProductDetailScreen(
        controller: widget.controller,
        product: product,
      ),
    ),
  );
  Future<void> _openCreateProduct(BuildContext context) =>
      Navigator.of(context).push(
        stockSlideRoute<void>(
          child: ProductCreateScreen(controller: widget.controller),
        ),
      );
}

class ProductCreateScreen extends StatefulWidget {
  const ProductCreateScreen({super.key, required this.controller});
  final StockProController controller;
  @override
  State<ProductCreateScreen> createState() => _ProductCreateScreenState();
}

class _ProductCreateScreenState extends State<ProductCreateScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _sku = TextEditingController();
  final _category = TextEditingController();
  final _purchaseUnit = TextEditingController(text: 'carton');
  final _baseUnit = TextEditingController(text: 'unité');
  final _units = TextEditingController(text: '1');
  final _purchasePrice = TextEditingController(text: '0');
  final _salePrice = TextEditingController(text: '0');
  final _reorder = TextEditingController(text: '0');
  bool _saving = false;
  String? _error;
  int? _supplierId;

  @override
  void initState() {
    super.initState();
    widget.controller.loadPurchasingData().then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    for (final field in [
      _name,
      _sku,
      _category,
      _purchaseUnit,
      _baseUnit,
      _units,
      _purchasePrice,
      _salePrice,
      _reorder,
    ]) {
      field.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.controller.createProduct({
        'name': _name.text.trim(),
        'sku': _sku.text.trim(),
        'category': _category.text.trim(),
        'purchase_unit': _purchaseUnit.text.trim(),
        'base_unit': _baseUnit.text.trim(),
        'units_per_purchase': _number(_units),
        'purchase_price': _number(_purchasePrice),
        'sale_price': _number(_salePrice),
        'reorder_level': _number(_reorder),
        'supplier': _supplierId,
      });
      if (!mounted) return;
      await showFlowResult(
        context,
        kind: FlowResultKind.success,
        title: 'Référence ajoutée',
        message: 'Le produit est disponible dans le catalogue.',
        primaryLabel: 'Voir le catalogue',
      );
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (mounted) {
        setState(() => _error = error.toString());
        await showFlowResult(
          context,
          kind: FlowResultKind.failure,
          title: 'Produit non ajouté',
          message: 'La référence n’a pas été créée.',
          detail: error.toString(),
          primaryLabel: 'Corriger le formulaire',
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text(
        'Nouvelle référence',
        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
      ),
    ),
    body: SafeArea(
      child: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          children: [
            const Text(
              'De quoi s’agit-il ?',
              style: TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.w900,
                letterSpacing: -.6,
              ),
            ),
            const SizedBox(height: 5),
            const Text(
              'Les unités seront verrouillées après le premier mouvement pour garder un historique juste.',
              style: TextStyle(color: StockColors.muted, fontSize: 12),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              _ErrorText(_error!),
            ],
            const SizedBox(height: 17),
            StockFormSection(
              title: 'Produit',
              subtitle: 'Identifie clairement la référence dans ton catalogue.',
              accent: StockColors.cardPink,
              child: Column(
                children: [
                  _field(_name, 'Nom du produit', required: true),
                  _field(_sku, 'Code / référence'),
                  _field(_category, 'Catégorie'),
                ],
              ),
            ),
            const SizedBox(height: StockTokens.space12),
            StockFormSection(
              title: 'Unités et conditionnement',
              subtitle: 'Exemple : un carton contient 12 bouteilles.',
              accent: StockColors.cardLavender,
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _field(
                          _purchaseUnit,
                          'Unité achetée',
                          required: true,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _field(
                          _baseUnit,
                          'Unité suivie',
                          required: true,
                        ),
                      ),
                    ],
                  ),
                  _field(
                    _units,
                    'Unités par conditionnement',
                    required: true,
                    number: true,
                    min: .001,
                    hint: 'Ex. 12 unités dans un carton',
                  ),
                ],
              ),
            ),
            const SizedBox(height: StockTokens.space12),
            StockFormSection(
              title: 'Prix et réapprovisionnement',
              subtitle: 'Définis tes prix et le niveau de stock à surveiller.',
              accent: StockColors.cardMint,
              child: Column(
                children: [
                  _field(
                    _purchasePrice,
                    'Coût du conditionnement (XOF)',
                    required: true,
                    number: true,
                  ),
                  _field(
                    _salePrice,
                    'Prix de vente par unité (XOF)',
                    required: true,
                    number: true,
                  ),
                  _field(
                    _reorder,
                    'Seuil d’alerte',
                    required: true,
                    number: true,
                  ),
                  if (widget.controller.suppliers.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(
                        bottom: StockTokens.space12,
                      ),
                      child: DropdownButtonFormField<int>(
                        initialValue: _supplierId,
                        decoration: const InputDecoration(
                          labelText: 'Fournisseur principal (facultatif)',
                        ),
                        items: widget.controller.suppliers
                            .map(
                              (supplier) => DropdownMenuItem(
                                value: supplier.id,
                                child: Text(
                                  '${supplier.name} · ${supplier.leadTimeDays} j',
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (value) =>
                            setState(() => _supplierId = value),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 50,
              child: FilledButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const CircularProgressIndicator()
                    : const Text(
                        'Ajouter au catalogue',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _field(
    TextEditingController controller,
    String label, {
    bool required = false,
    bool number = false,
    double min = 0,
    String? hint,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: StockTokens.space12),
    child: StockTextField(
      controller: controller,
      label: label,
      hint: hint,
      keyboardType: number
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.text,
      validator: (value) {
        if (required && (value == null || value.trim().isEmpty))
          return 'Ce champ est requis.';
        if (number && value != null && value.isNotEmpty) {
          final numberValue = double.tryParse(value.replaceAll(',', '.'));
          if (numberValue == null || numberValue < min)
            return 'Saisis un nombre supérieur ou égal à $min.';
        }
        return null;
      },
    ),
  );

  double _number(TextEditingController field) =>
      double.parse(field.text.replaceAll(',', '.'));
}

class _ErrorText extends StatelessWidget {
  const _ErrorText(this.message);
  final String message;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.primary.withValues(alpha: .14),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text(message, style: const TextStyle(fontSize: 12)),
  );
}
