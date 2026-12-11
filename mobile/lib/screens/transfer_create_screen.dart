import 'package:flutter/material.dart';

import '../core/models.dart';
import '../core/stock_controller.dart';
import '../core/theme/app_theme.dart';
import '../widgets/stock_widgets.dart';
import '../widgets/stock_components.dart';
import 'flow_result_screen.dart';

class TransferCreateScreen extends StatefulWidget {
  const TransferCreateScreen({super.key, required this.controller});
  final StockProController controller;
  @override
  State<TransferCreateScreen> createState() => _TransferCreateScreenState();
}

class _TransferCreateScreenState extends State<TransferCreateScreen> {
  final _form = GlobalKey<FormState>();
  final _quantity = TextEditingController();
  final _note = TextEditingController();
  BusinessSpace? _destination;
  StockProduct? _sourceProduct;
  StockProduct? _destinationProduct;
  List<StockProduct> _destinationProducts = const [];
  bool _loadingProducts = false;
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
    final destinations = widget.controller.businesses
        .where((b) => b.id != widget.controller.business?.id)
        .toList();
    final accent = Theme.of(context).colorScheme.primary;
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Nouveau transfert',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 5, 20, 28),
          children: [
            const Text(
              'Déplacer du stock',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                letterSpacing: -.7,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'La quantité est retirée du départ à l’envoi, puis ajoutée à destination après confirmation.',
              style: TextStyle(color: StockColors.muted, fontSize: 12),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              _errorCard(_error!, accent),
            ],
            const SizedBox(height: 16),
            StockFormSection(
              title: 'Point de départ',
              accent: StockColors.cardPink,
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.storefront_outlined),
                title: Text(
                  widget.controller.business?.name ?? 'Point de départ',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  '${StockPalette.forRole(widget.controller.business?.role).roleLabel} · ${widget.controller.business?.currency ?? 'XOF'}',
                ),
              ),
            ),
            const SizedBox(height: 12),
            StockFormSection(
              title: 'Destination',
              accent: StockColors.cardLavender,
              child: DropdownButtonFormField<BusinessSpace>(
                initialValue: _destination,
                decoration: const InputDecoration(
                  labelText: 'Boutique de destination',
                ),
                items: destinations
                    .map(
                      (business) => DropdownMenuItem(
                        value: business,
                        child: Text(business.name),
                      ),
                    )
                    .toList(),
                onChanged: (value) async {
                  setState(() {
                    _destination = value;
                    _destinationProduct = null;
                    _destinationProducts = const [];
                    _loadingProducts = value != null;
                  });
                  if (value == null) return;
                  try {
                    final products = await widget.controller.repository
                        .products(value.id);
                    if (mounted)
                      setState(() {
                        _destinationProducts = products;
                        _loadingProducts = false;
                      });
                  } catch (error) {
                    if (mounted)
                      setState(() {
                        _loadingProducts = false;
                        _error = error.toString();
                      });
                  }
                },
                validator: (value) =>
                    value == null ? 'Choisis une boutique.' : null,
              ),
            ),
            const SizedBox(height: 12),
            StockFormSection(
              title: 'Article et quantité',
              subtitle: 'La quantité doit être disponible au point de départ.',
              accent: StockColors.cardMint,
              child: Column(
                children: [
                  DropdownButtonFormField<StockProduct>(
                    initialValue: _sourceProduct,
                    decoration: const InputDecoration(
                      labelText: 'Produit à envoyer',
                    ),
                    items: widget.controller.products
                        .map(
                          (product) => DropdownMenuItem(
                            value: product,
                            child: Text(
                              '${product.name} · ${formatQuantity(product.stock)} ${product.baseUnit}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (value) => setState(() {
                      _sourceProduct = value;
                      _destinationProduct = null;
                    }),
                    validator: (value) =>
                        value == null ? 'Choisis un produit.' : null,
                  ),
                  if (_destination != null) ...[
                    const SizedBox(height: 10),
                    if (_loadingProducts)
                      const LinearProgressIndicator(minHeight: 2)
                    else
                      DropdownButtonFormField<StockProduct>(
                        initialValue: _destinationProduct,
                        decoration: const InputDecoration(
                          labelText: 'Produit équivalent à destination',
                        ),
                        items: _destinationProducts
                            .where(
                              (product) =>
                                  _sourceProduct == null ||
                                  product.baseUnit == _sourceProduct!.baseUnit,
                            )
                            .map(
                              (product) => DropdownMenuItem(
                                value: product,
                                child: Text(
                                  product.name,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (value) =>
                            setState(() => _destinationProduct = value),
                        validator: (value) =>
                            _destination != null && value == null
                            ? 'Choisis un article avec la même unité.'
                            : null,
                      ),
                  ],
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _quantity,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Quantité',
                      suffixText: _sourceProduct?.baseUnit,
                    ),
                    validator: (value) {
                      final number = double.tryParse(
                        (value ?? '').replaceAll(',', '.'),
                      );
                      if (number == null || number <= 0)
                        return 'Saisis une quantité positive.';
                      if (_sourceProduct != null &&
                          number > _sourceProduct!.stock)
                        return 'Stock disponible : ${formatQuantity(_sourceProduct!.stock)}.';
                      return null;
                    },
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _note,
                    maxLength: 240,
                    decoration: const InputDecoration(
                      labelText: 'Note (facultatif)',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 9),
            Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: .13),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline_rounded, size: 18),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Un collègue autorisé dans la boutique d’arrivée devra confirmer la réception. Tu peux annuler tant que ce n’est pas réceptionné.',
                      style: TextStyle(fontSize: 11),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 15),
            SizedBox(
              height: 50,
              child: FilledButton(
                onPressed: _saving || destinations.isEmpty ? null : _save,
                child: _saving
                    ? const CircularProgressIndicator()
                    : const Text(
                        'Créer le transfert',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate() ||
        _destination == null ||
        _sourceProduct == null ||
        _destinationProduct == null)
      return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.controller.createTransfer(
        destinationBusinessId: _destination!.id,
        sourceProductId: _sourceProduct!.id,
        destinationProductId: _destinationProduct!.id,
        quantity: double.parse(_quantity.text.replaceAll(',', '.')),
        note: _note.text,
      );
      if (!mounted) return;
      await showFlowResult(
        context,
        kind: FlowResultKind.success,
        title: 'Transfert préparé',
        message:
            'Le stock est réservé au départ. La boutique destinataire devra confirmer la réception.',
        primaryLabel: 'Voir les transferts',
      );
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (mounted) {
        setState(() => _error = error.toString());
        await showFlowResult(
          context,
          kind: FlowResultKind.failure,
          title: 'Transfert non créé',
          message: 'Aucun stock n’a été déplacé.',
          detail: error.toString(),
          primaryLabel: 'Revenir au formulaire',
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _errorCard(String value, Color accent) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: accent.withValues(alpha: .15),
      borderRadius: BorderRadius.circular(13),
    ),
    child: Text(value, style: const TextStyle(fontSize: 12)),
  );
}
