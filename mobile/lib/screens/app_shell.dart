import 'package:flutter/material.dart';

import '../core/stock_controller.dart';
import '../core/theme/app_theme.dart';
import 'activity_screen.dart';
import 'dashboard_screen.dart';
import 'movement_sheet.dart';
import 'product_screen.dart';
import 'profile_screen.dart';

class StockAppShell extends StatefulWidget {
  const StockAppShell({super.key, required this.controller});
  final StockProController controller;

  @override
  State<StockAppShell> createState() => _StockAppShellState();
}

class _StockAppShellState extends State<StockAppShell> {
  String? _lastNotice;
  late final PageController _pageController = PageController(
    initialPage: widget.controller.selectedTab,
  );
  late int _observedTab = widget.controller.selectedTab;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_controllerChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_controllerChanged);
    _pageController.dispose();
    super.dispose();
  }

  void _controllerChanged() {
    final index = widget.controller.selectedTab;
    if (index != _observedTab) {
      _observedTab = index;
      if (_pageController.hasClients) {
        _pageController.animateToPage(
          index,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
        );
      }
    }
    _showNotice();
  }

  void _showNotice() {
    final notice = widget.controller.noticeMessage;
    if (notice == null || notice == _lastNotice || !mounted) return;
    _lastNotice = notice;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(notice)));
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final pages = [
      DashboardScreen(controller: controller),
      ProductScreen(controller: controller),
      ActivityScreen(controller: controller),
      ProfileScreen(controller: controller),
    ];
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            if (controller.errorMessage != null)
              MaterialBanner(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                content: Text(
                  controller.errorMessage!,
                  style: const TextStyle(fontSize: 12),
                ),
                leading: Icon(
                  Icons.info_outline,
                  color: Theme.of(context).colorScheme.primary,
                ),
                actions: [
                  TextButton(
                    onPressed: controller.refreshCurrent,
                    child: const Text('Réessayer'),
                  ),
                ],
              ),
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                onPageChanged: (index) {
                  _observedTab = index;
                  if (controller.selectedTab != index) {
                    controller.selectTab(index);
                  }
                },
                children: pages,
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: controller.products.isEmpty
            ? controller.canManageStock
                  ? () => controller.selectTab(1)
                  : null
            : () => showMovementSheet(context, controller),
        tooltip: controller.products.isEmpty
            ? controller.canManageStock
                  ? 'Ajouter un premier produit'
                  : 'Aucun article disponible'
            : 'Enregistrer une vente ou un mouvement',
        child: Icon(
          controller.products.isEmpty
              ? Icons.inventory_2_outlined
              : Icons.add_rounded,
          size: 27,
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: BottomAppBar(
        color: StockColors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 6,
        shape: const CircularNotchedRectangle(),
        notchMargin: 8,
        height: 78,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _NavItem(
              icon: Icons.space_dashboard_rounded,
              label: 'Accueil',
              selected: controller.selectedTab == 0,
              onTap: () => _select(controller, 0),
            ),
            _NavItem(
              icon: Icons.inventory_2_rounded,
              label: 'Stock',
              selected: controller.selectedTab == 1,
              onTap: () => _select(controller, 1),
            ),
            const SizedBox(width: 54),
            _NavItem(
              icon: Icons.swap_horiz_rounded,
              label: 'Activité',
              selected: controller.selectedTab == 2,
              onTap: () => _select(controller, 2),
            ),
            _NavItem(
              icon: Icons.person_rounded,
              label: 'Profil',
              selected: controller.selectedTab == 3,
              onTap: () => _select(controller, 3),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _select(StockProController controller, int index) async {
    controller.selectTab(index);
    await controller.refreshCurrent();
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Expanded(
    child: InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 21,
            color: selected ? StockColors.ink : StockColors.muted,
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              color: selected ? StockColors.ink : StockColors.muted,
            ),
          ),
        ],
      ),
    ),
  );
}
