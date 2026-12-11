import 'package:flutter/material.dart';

import '../core/models.dart';
import '../core/stock_controller.dart';
import '../core/theme/app_theme.dart';
import '../widgets/stock_components.dart';
import '../widgets/stock_widgets.dart';
import 'flow_result_screen.dart';

Future<void> showMovementSheet(
  BuildContext context,
  StockProController controller, {
  StockProduct? initialProduct,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: Colors.transparent,
  showDragHandle: false,
  builder: (_) =>
      MovementSheet(controller: controller, initialProduct: initialProduct),
);

class MovementSheet extends StatefulWidget {
  const MovementSheet({
    super.key,
    required this.controller,
    this.initialProduct,
  });
  final StockProController controller;
  final StockProduct? initialProduct;
  @override
  State<MovementSheet> createState() => _MovementSheetState();
}

class _MovementSheetState extends State<MovementSheet> {
  final _formKey = GlobalKey<FormState>();
  final _quantity = TextEditingController();
  final _note = TextEditingController();
  late StockProduct? _product = widget.initialProduct;
  String _type = 'sale';
  String _direction = 'decrease';
  bool _usePurchaseUnit = false;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _quantity.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final products = widget.controller.products;
    final accent = Theme.of(context).colorScheme.primary;
    final unit = _usePurchaseUnit ? _product?.purchaseUnit : _product?.baseUnit;
    final canEditStock = widget.controller.canManageStock;
    final choices = <(String, String)>[
      ('sale', 'Vente'),
      if (canEditStock) ('in', 'Entrée'),
      if (canEditStock) ('loss', 'Perte / casse'),
      if (canEditStock) ('adjustment', 'Ajustement'),
    ];
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .9,
        ),
        decoration: const BoxDecoration(
          color: StockColors.paper,
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 22),
            shrinkWrap: true,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: StockColors.line,
                    borderRadius: BorderRadius.circular(9),
                  ),
                ),
              ),
              const SizedBox(height: 17),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Un mouvement, c’est noté.',
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -.5,
                          ),
                        ),
                        const SizedBox(height: 3),
                        const Text(
                          'Choisis le produit, l’opération et la quantité.',
                          style: TextStyle(
                            color: StockColors.muted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: .15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(_error!, style: const TextStyle(fontSize: 12)),
                ),
              ],
              const SizedBox(height: 14),
              StockFormSection(
                title: 'Article et mouvement',
                subtitle: 'Choisis l’article puis le type d’opération.',
                accent: StockColors.cardLavender,
                child: Column(
                  children: [
                    DropdownButtonFormField<StockProduct>(
                      initialValue: _product,
                      decoration: const InputDecoration(labelText: 'Article'),
                      items: products
                          .map(
                            (item) => DropdownMenuItem(
                              value: item,
                              child: Text(
                                item.name,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (value) => setState(() {
                        _product = value;
                        _usePurchaseUnit = false;
                      }),
                      validator: (value) =>
                          value == null ? 'Choisis un produit.' : null,
                    ),
                    const SizedBox(height: 11),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: choices
                          .map(
                            (choice) => _MovementChoice(
                              label: choice.$2,
                              selected: _type == choice.$1,
                              onTap: () => setState(() {
                                _type = choice.$1;
                                if (choice.$1 == 'adjustment') {
                                  _direction = 'decrease';
                                }
                              }),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              StockFormSection(
                title: 'Quantité',
                subtitle:
                    'La valeur saisie est convertie dans l’unité du stock.',
                accent: StockColors.cardMint,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextFormField(
                      controller: _quantity,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: 'Quantité',
                        hintText: '0',
                        suffixText: unit,
                      ),
                      validator: (value) {
                        final parsed = double.tryParse(
                          (value ?? '').replaceAll(',', '.'),
                        );
                        if (parsed == null || parsed <= 0) {
                          return 'Saisis une quantité positive.';
                        }
                        return null;
                      },
                    ),
                    if (_product != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        _usePurchaseUnit
                            ? '1 ${_product!.purchaseUnit} = ${formatQuantity(_product!.unitsPerPurchase)} ${_product!.baseUnit}'
                            : 'Saisie en ${_product!.baseUnit}',
                        style: const TextStyle(
                          color: StockColors.muted,
                          fontSize: 10,
                        ),
                      ),
                      if (_product!.purchaseUnit != _product!.baseUnit)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: () => setState(
                              () => _usePurchaseUnit = !_usePurchaseUnit,
                            ),
                            icon: const Icon(
                              Icons.swap_horiz_rounded,
                              size: 17,
                            ),
                            label: Text(
                              'Saisir en ${_usePurchaseUnit ? _product!.baseUnit : _product!.purchaseUnit}',
                            ),
                          ),
                        ),
                    ],
                    if (_type == 'adjustment') ...[
                      const SizedBox(height: 10),
                      SegmentedButton<String>(
                        segments: const [
                          ButtonSegment(
                            value: 'increase',
                            label: Text('Ajouter'),
                            icon: Icon(Icons.add_rounded),
                          ),
                          ButtonSegment(
                            value: 'decrease',
                            label: Text('Retirer'),
                            icon: Icon(Icons.remove_rounded),
                          ),
                        ],
                        selected: {_direction},
                        onSelectionChanged: (selection) =>
                            setState(() => _direction = selection.first),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 10),
              const SizedBox(height: 10),
              TextFormField(
                controller: _note,
                maxLength: 240,
                decoration: const InputDecoration(
                  labelText: 'Note (facultatif)',
                  hintText: 'Référence, casse, précision…',
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 50,
                child: FilledButton.icon(
                  onPressed: _saving || products.isEmpty ? null : _save,
                  icon: _saving
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.check_rounded),
                  label: Text(
                    _saving ? 'Enregistrement…' : 'Valider le mouvement',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _product == null) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final amount = double.parse(_quantity.text.replaceAll(',', '.'));
      final result = await widget.controller.submitMovement(
        product: _product!,
        type: _type,
        quantity: amount,
        unit: _usePurchaseUnit ? _product!.purchaseUnit : _product!.baseUnit,
        note: _note.text,
        direction: _type == 'adjustment' ? _direction : null,
      );
      if (!mounted) return;
      await showFlowResult(
        context,
        kind: FlowResultKind.success,
        title: result == MovementSubmissionResult.queuedOffline
            ? 'Vente gardée sur ce téléphone'
            : 'Mouvement enregistré',
        message: result == MovementSubmissionResult.queuedOffline
            ? 'La vente sera envoyée dès que le réseau revient.'
            : 'Le stock et le journal ont été mis à jour.',
        detail: result == MovementSubmissionResult.queuedOffline
            ? 'Elle reste visible dans Profil > Ventes en attente.'
            : null,
        primaryLabel: 'Terminer',
      );
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (mounted) {
        setState(() => _error = error.toString());
        await showFlowResult(
          context,
          kind: FlowResultKind.failure,
          title: 'Mouvement non enregistré',
          message: 'Le stock n’a pas été modifié.',
          detail: error.toString(),
          primaryLabel: 'Revenir au formulaire',
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}

class _MovementChoice extends StatelessWidget {
  const _MovementChoice({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(99),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? accent.withValues(alpha: .22) : StockColors.white,
          border: Border.all(color: selected ? accent : StockColors.line),
          borderRadius: BorderRadius.circular(99),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: StockColors.ink,
          ),
        ),
      ),
    );
  }
}
