import 'package:flutter/material.dart';

import '../core/models.dart';
import '../core/stock_controller.dart';
import '../core/theme/app_theme.dart';
import '../widgets/stock_widgets.dart';
import '../widgets/routing.dart';
import 'flow_result_screen.dart';
import 'transfer_create_screen.dart';

Future<bool> _confirmTransferAction(
  BuildContext context, {
  required String title,
  required String message,
  required String actionLabel,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Garder'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(actionLabel),
          ),
        ],
      ),
    ) ??
    false;

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, required this.controller});
  final StockProController controller;

  @override
  Widget build(BuildContext context) {
    final user = controller.user;
    final business = controller.business;
    final palette = StockPalette.forRole(business?.role);
    final initials = user?.firstName.isNotEmpty == true
        ? user!.firstName.substring(0, 1)
        : (user?.email.isNotEmpty == true ? user!.email.substring(0, 1) : 'S');
    return RefreshIndicator(
      color: palette.accent,
      onRefresh: controller.refreshCurrent,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 116),
        children: [
          const Text(
            'Mon espace',
            style: TextStyle(
              fontSize: 26,
              height: 1.1,
              fontWeight: FontWeight.w900,
              letterSpacing: -.8,
            ),
          ),
          const SizedBox(height: 15),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: palette.accent,
                    foregroundColor: StockColors.ink,
                    child: Text(
                      initials.toUpperCase(),
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 18,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.displayName ?? 'Compte LE RAYON',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          user?.email ?? '',
                          style: const TextStyle(
                            color: StockColors.muted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: palette.accentSoft,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      palette.roleLabel,
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          StockSectionTitle('Espace de travail'),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                for (var i = 0; i < controller.businesses.length; i++) ...[
                  _BusinessRow(
                    business: controller.businesses[i],
                    selected: business?.id == controller.businesses[i].id,
                    onTap: () =>
                        controller.selectBusiness(controller.businesses[i]),
                  ),
                  if (i < controller.businesses.length - 1)
                    const Divider(height: 1, indent: 14, endIndent: 14),
                ],
              ],
            ),
          ),
          if (controller.pendingSales > 0) ...[
            const SizedBox(height: 17),
            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: palette.accentSoft,
                borderRadius: BorderRadius.circular(17),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.cloud_upload_outlined,
                        color: palette.accent,
                        size: 19,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${controller.pendingSales} vente${controller.pendingSales == 1 ? '' : 's'} sur cet appareil',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'En attente de connexion. LE RAYON les synchronisera puis recalculera le stock.',
                    style: TextStyle(fontSize: 11, color: StockColors.inkSoft),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      TextButton(
                        onPressed: controller.synchronizePendingSales,
                        child: const Text('Synchroniser'),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: () => _confirmClear(context),
                        child: const Text(
                          'Effacer',
                          style: TextStyle(color: StockColors.inkSoft),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 20),
          StockSectionTitle('Outils du quotidien'),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                _ActionRow(
                  icon: Icons.shopping_cart_outlined,
                  title: 'Commandes fournisseurs',
                  subtitle: 'Fournisseurs, brouillons et réceptions',
                  onTap: () => _showPurchasing(context),
                ),
                const Divider(height: 1, indent: 57),
                _ActionRow(
                  icon: Icons.swap_horiz_rounded,
                  title: 'Transferts',
                  subtitle: 'Entre tes points de vente',
                  onTap: () => _showTransfers(context),
                ),
                const Divider(height: 1, indent: 57),
                _ActionRow(
                  icon: Icons.history_rounded,
                  title: 'Historique des actions',
                  subtitle: 'Opérations et comptes associés',
                  onTap: () => _showAudit(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: controller.signOut,
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Se déconnecter'),
          ),
          const SizedBox(height: 12),
          const Center(
            child: Text(
              'LE RAYON · TON STOCK, SANS ANGLE MORT',
              style: TextStyle(
                fontSize: 9,
                letterSpacing: 1.1,
                fontWeight: FontWeight.w800,
                color: StockColors.muted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmClear(BuildContext context) async {
    final clear = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Effacer les ventes en attente ?'),
        content: const Text(
          'Ces ventes ne sont pas encore sur le serveur. Les effacer les supprimera définitivement de cet appareil.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Garder'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Effacer'),
          ),
        ],
      ),
    );
    if (clear == true) {
      await controller.clearPendingSales();
      if (!context.mounted) return;
      await showFlowResult(
        context,
        kind: FlowResultKind.success,
        title: 'Ventes en attente effacées',
        message: 'Les ventes locales ont été supprimées de cet appareil.',
      );
    }
  }

  Future<void> _showTransfers(BuildContext context) async {
    await controller.loadProfileData();
    if (!context.mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => TransferPanel(controller: controller),
    );
  }

  Future<void> _showAudit(BuildContext context) async {
    await controller.loadProfileData();
    if (!context.mounted) return;
    await Navigator.push(
      context,
      stockSlideRoute<void>(child: AuditHistoryScreen(controller: controller)),
    );
  }

  Future<void> _showPurchasing(BuildContext context) async {
    await controller.loadPurchasingData();
    if (!context.mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            18,
            20,
            MediaQuery.viewInsetsOf(context).bottom + 20,
          ),
          child: SizedBox(
            height: MediaQuery.sizeOf(context).height * .78,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Commandes fournisseurs',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => _newSupplier(context, setSheetState),
                      icon: const Icon(Icons.person_add_alt_1_rounded),
                      tooltip: 'Ajouter un fournisseur',
                    ),
                  ],
                ),
                Text(
                  '${controller.suppliers.length} fournisseur(s) · ${controller.purchaseOrders.length} commande(s)',
                  style: const TextStyle(
                    color: StockColors.muted,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 12),
                if (controller.suppliers.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      'Ajoute un fournisseur avec son délai habituel pour préparer les commandes et estimer la date attendue.',
                    ),
                  ),
                Expanded(
                  child: controller.purchaseOrders.isEmpty
                      ? const Center(
                          child: Text(
                            'Aucune commande pour le moment. Crée un brouillon depuis le radar anti-rupture.',
                          ),
                        )
                      : ListView.separated(
                          itemCount: controller.purchaseOrders.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final order = controller.purchaseOrders[index];
                            final products = order.lines
                                .map(
                                  (line) =>
                                      '${line['product_name']} × ${line['packages']} ${line['purchase_unit']}',
                                )
                                .join(', ');
                            return Card(
                              child: Padding(
                                padding: const EdgeInsets.all(13),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            order.supplierName,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                        Text(
                                          order.statusLabel,
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: StockColors.muted,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      products,
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                    Text(
                                      'Total estimé ${formatXof(order.total)} · arrivée visée ${order.expectedAt}',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: StockColors.muted,
                                      ),
                                    ),
                                    if (controller.canManageStock &&
                                        order.status == 'draft')
                                      Align(
                                        alignment: Alignment.centerRight,
                                        child: TextButton.icon(
                                          onPressed: () async {
                                            await controller
                                                .updatePurchaseOrder(
                                                  order.id,
                                                  'order',
                                                );
                                            setSheetState(() {});
                                          },
                                          icon: const Icon(
                                            Icons.outgoing_mail,
                                            size: 17,
                                          ),
                                          label: const Text('Marquer envoyée'),
                                        ),
                                      ),
                                    if (controller.canManageStock &&
                                        order.status == 'ordered')
                                      Align(
                                        alignment: Alignment.centerRight,
                                        child: FilledButton.tonalIcon(
                                          onPressed: () async {
                                            await controller
                                                .updatePurchaseOrder(
                                                  order.id,
                                                  'receive',
                                                );
                                            setSheetState(() {});
                                          },
                                          icon: const Icon(
                                            Icons.inventory_rounded,
                                            size: 17,
                                          ),
                                          label: const Text('Réceptionner'),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _newSupplier(
    BuildContext context,
    void Function(void Function()) setSheetState,
  ) async {
    if (!controller.canManageStock) return;
    final supplier = await showDialog<_SupplierInput>(
      context: context,
      builder: (_) => const _SupplierDialog(),
    );
    if (supplier != null) {
      try {
        await controller.createSupplier(
          name: supplier.name,
          phone: supplier.phone,
          leadDays: supplier.leadDays,
        );
        setSheetState(() {});
      } catch (error) {
        if (context.mounted)
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Fournisseur non créé : $error')),
          );
      }
    }
  }
}

class _SupplierInput {
  const _SupplierInput(this.name, this.phone, this.leadDays);
  final String name;
  final String phone;
  final int leadDays;
}

class _SupplierDialog extends StatefulWidget {
  const _SupplierDialog();
  @override
  State<_SupplierDialog> createState() => _SupplierDialogState();
}

class _SupplierDialogState extends State<_SupplierDialog> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _days = TextEditingController(text: '3');
  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _days.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Nouveau fournisseur'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          controller: _name,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Nom'),
        ),
        TextField(
          controller: _phone,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(
            labelText: 'Téléphone (facultatif)',
          ),
        ),
        TextField(
          controller: _days,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Délai habituel en jours',
          ),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Annuler'),
      ),
      FilledButton(
        onPressed: () {
          final days = int.tryParse(_days.text);
          if (_name.text.trim().isEmpty ||
              days == null ||
              days < 0 ||
              days > 365)
            return;
          Navigator.pop(
            context,
            _SupplierInput(_name.text.trim(), _phone.text.trim(), days),
          );
        },
        child: const Text('Enregistrer'),
      ),
    ],
  );
}

class _BusinessRow extends StatelessWidget {
  const _BusinessRow({
    required this.business,
    required this.selected,
    required this.onTap,
  });
  final BusinessSpace business;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => ListTile(
    onTap: onTap,
    leading: CircleAvatar(
      radius: 17,
      backgroundColor: selected
          ? Theme.of(context).colorScheme.primary
          : StockColors.cardMuted,
      child: Icon(Icons.storefront_outlined, size: 17, color: StockColors.ink),
    ),
    title: Text(
      business.name,
      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
    ),
    subtitle: Text(
      StockPalette.forRole(business.role).roleLabel,
      style: const TextStyle(fontSize: 10, color: StockColors.muted),
    ),
    trailing: selected
        ? Icon(
            Icons.check_circle_rounded,
            color: Theme.of(context).colorScheme.primary,
            size: 19,
          )
        : const Icon(Icons.chevron_right_rounded, color: StockColors.muted),
  );
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => ListTile(
    onTap: onTap,
    leading: Container(
      width: 37,
      height: 37,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary.withValues(alpha: .15),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, size: 18, color: StockColors.ink),
    ),
    title: Text(
      title,
      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
    ),
    subtitle: Text(
      subtitle,
      style: const TextStyle(fontSize: 10, color: StockColors.muted),
    ),
    trailing: const Icon(Icons.chevron_right_rounded, color: StockColors.muted),
  );
}

class TransferPanel extends StatelessWidget {
  const TransferPanel({super.key, required this.controller});
  final StockProController controller;
  @override
  Widget build(BuildContext context) {
    final business = controller.business;
    final canCreate =
        controller.canManageStock && controller.businesses.length > 1;
    final transfers = controller.transfers;
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 38,
            height: 4,
            decoration: BoxDecoration(
              color: StockColors.line,
              borderRadius: BorderRadius.circular(20),
            ),
          ),
          const SizedBox(height: 15),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Transferts',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                ),
              ),
              if (canCreate)
                FilledButton.icon(
                  onPressed: () async {
                    Navigator.pop(context);
                    await Navigator.push(
                      context,
                      stockSlideRoute<void>(
                        child: TransferCreateScreen(controller: controller),
                      ),
                    );
                  },
                  icon: const Icon(Icons.add, size: 17),
                  label: const Text('Nouveau'),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Flexible(
            child: transfers.isEmpty
                ? const StockEmptyState(
                    title: 'Aucun transfert récent',
                    message: 'Les envois entre tes boutiques apparaîtront ici.',
                    icon: Icons.swap_horiz_rounded,
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    itemCount: transfers.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final item = transfers[index];
                      final receivingHere =
                          item.destinationBusinessId == business?.id;
                      final sendingHere = item.sourceBusinessId == business?.id;
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${item.sourceName}  →  ${item.destinationName}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Theme.of(context).colorScheme.primary
                                        .withValues(alpha: .16),
                                    borderRadius: BorderRadius.circular(30),
                                  ),
                                  child: Text(
                                    item.statusLabel,
                                    style: const TextStyle(
                                      fontSize: 9,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Transfert #${item.id} · ${formatWhen(item.createdAt)}',
                              style: const TextStyle(
                                color: StockColors.muted,
                                fontSize: 10,
                              ),
                            ),
                            if (item.status == 'in_transit' && receivingHere)
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton(
                                  onPressed: () async {
                                    if (!await _confirmTransferAction(
                                      context,
                                      title: 'Confirmer la réception ?',
                                      message:
                                          'Le stock sera ajouté à cette boutique et le transfert sera clôturé.',
                                      actionLabel: 'Réceptionner',
                                    )) {
                                      return;
                                    }
                                    final received = await controller
                                        .receiveTransfer(item.id);
                                    if (!context.mounted) return;
                                    await showFlowResult(
                                      context,
                                      kind: received
                                          ? FlowResultKind.success
                                          : FlowResultKind.failure,
                                      title: received
                                          ? 'Réception confirmée'
                                          : 'Réception non confirmée',
                                      message: received
                                          ? 'Le stock a été ajouté à cette boutique.'
                                          : 'Le transfert reste en attente.',
                                      detail: received
                                          ? null
                                          : controller.errorMessage,
                                    );
                                  },
                                  child: const Text('Confirmer la réception'),
                                ),
                              ),
                            if (item.status == 'in_transit' &&
                                sendingHere &&
                                controller.canManageStock)
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton(
                                  onPressed: () async {
                                    if (!await _confirmTransferAction(
                                      context,
                                      title: 'Annuler ce transfert ?',
                                      message:
                                          'Le stock réservé sera rendu à la boutique de départ.',
                                      actionLabel: 'Annuler le transfert',
                                    )) {
                                      return;
                                    }
                                    final cancelled = await controller
                                        .cancelTransfer(item.id);
                                    if (!context.mounted) return;
                                    await showFlowResult(
                                      context,
                                      kind: cancelled
                                          ? FlowResultKind.success
                                          : FlowResultKind.failure,
                                      title: cancelled
                                          ? 'Transfert annulé'
                                          : 'Transfert non annulé',
                                      message: cancelled
                                          ? 'Le stock a été rendu au point de départ.'
                                          : 'Aucun changement n’a été appliqué.',
                                      detail: cancelled
                                          ? null
                                          : controller.errorMessage,
                                    );
                                  },
                                  child: const Text(
                                    'Annuler et rendre le stock',
                                  ),
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class AuditHistoryScreen extends StatelessWidget {
  const AuditHistoryScreen({super.key, required this.controller});
  final StockProController controller;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text(
        'Historique des actions',
        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
      ),
    ),
    body: controller.auditEntries.isEmpty
        ? const StockEmptyState(
            title: 'Historique vide',
            message: 'Les actions apparaîtront ici.',
            icon: Icons.history_rounded,
          )
        : ListView.separated(
            padding: const EdgeInsets.all(18),
            itemCount: controller.auditEntries.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final item = controller.auditEntries[index];
              return Card(
                child: ListTile(
                  leading: Icon(
                    Icons.manage_history_rounded,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  title: Text(
                    item.description,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    '${item.actor} · ${formatWhen(item.createdAt)}',
                    style: const TextStyle(
                      fontSize: 10,
                      color: StockColors.muted,
                    ),
                  ),
                ),
              );
            },
          ),
  );
}

class ReorderIdeasScreen extends StatefulWidget {
  const ReorderIdeasScreen({super.key, required this.controller});
  final StockProController controller;
  @override
  State<ReorderIdeasScreen> createState() => _ReorderIdeasScreenState();
}

class _ReorderIdeasScreenState extends State<ReorderIdeasScreen> {
  final _budget = TextEditingController();
  @override
  void dispose() {
    _budget.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final needs = widget.controller.products.where((p) => p.isLow).toList();
    final sales = <int, double>{};
    final since = DateTime.now().subtract(const Duration(days: 30));
    for (final movement in widget.controller.movements.where(
      (m) => m.type == 'sale' && (m.createdAt?.isAfter(since) ?? false),
    )) {
      sales.update(
        movement.productId,
        (sum) => sum + movement.quantityDelta.abs(),
        ifAbsent: () => movement.quantityDelta.abs(),
      );
    }
    final budget = double.tryParse(_budget.text.replaceAll(',', '.'));
    var remaining = budget;
    final suggestions =
        <
          ({
            StockProduct product,
            double packages,
            double amount,
            double avgDaily,
          })
        >[];
    for (final product in needs) {
      final average = (sales[product.id] ?? 0) / 30;
      final target = [
        product.reorderLevel * 2,
        average * 14,
        1.0,
      ].reduce((a, b) => a > b ? a : b);
      var packages = ((target - product.stock) / product.unitsPerPurchase)
          .ceilToDouble();
      var amount = packages * product.purchasePrice;
      if (remaining != null && product.purchasePrice > 0) {
        packages =
            packages < (remaining / product.purchasePrice).floorToDouble()
            ? packages
            : (remaining / product.purchasePrice).floorToDouble();
        amount = packages * product.purchasePrice;
        remaining -= amount;
      }
      suggestions.add((
        product: product,
        packages: packages,
        amount: amount,
        avgDaily: average,
      ));
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Réapprovisionnement',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const Text(
            'Une proposition, pas une commande.',
            style: TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.w900,
              letterSpacing: -.5,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Seuils et ventes récentes aident à préparer les quantités. Vérifie chaque ligne avant achat.',
            style: TextStyle(color: StockColors.muted, fontSize: 12),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _budget,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Budget disponible (XOF)',
              prefixIcon: Icon(Icons.account_balance_wallet_outlined),
            ),
          ),
          const SizedBox(height: 13),
          if (suggestions.isEmpty)
            const Card(
              child: StockEmptyState(
                title: 'Aucun produit sous son seuil',
                message:
                    'Quand le stock passera sous un seuil, la proposition sera affichée ici.',
                icon: Icons.check_circle_outline_rounded,
              ),
            )
          else
            ...suggestions.map(
              (item) => Card(
                margin: const EdgeInsets.only(bottom: 9),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.product.name,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${formatQuantity(item.product.stock)} ${item.product.baseUnit} · ${formatQuantity(item.avgDaily)} vendue(s) / jour',
                        style: const TextStyle(
                          color: StockColors.muted,
                          fontSize: 10,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${formatQuantity(item.packages)} ${item.product.purchaseUnit} suggéré(s)',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          Text(
                            formatXof(item.amount),
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.primary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          if (suggestions.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                budget == null
                    ? 'Estimations au prix d’achat enregistré. Les quantités sont à confirmer.'
                    : 'Budget indicatif restant : ${formatXof(remaining ?? 0)}',
                style: const TextStyle(color: StockColors.muted, fontSize: 11),
              ),
            ),
        ],
      ),
    );
  }
}
