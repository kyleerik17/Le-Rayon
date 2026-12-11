import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/api_client.dart';
import 'core/stock_controller.dart';
import 'core/stock_repository.dart';
import 'core/theme/app_theme.dart';
import 'screens/app_shell.dart';
import 'screens/intro_flow.dart';
import 'screens/login_screen.dart';
import 'widgets/stock_widgets.dart';

class StockProApp extends StatefulWidget {
  const StockProApp({super.key});

  @override
  State<StockProApp> createState() => _StockProAppState();
}

class _StockProAppState extends State<StockProApp> {
  static const _onboardingKey = 'stockpro.onboarding.completed.v1';
  late final StockProController _controller;
  final _preferences = SharedPreferencesAsync();
  bool _splashFinished = false;
  bool _hasCompletedOnboarding = false;

  @override
  void initState() {
    super.initState();
    _controller = StockProController(StockRepository(ApiClient()));
    _controller.bootstrap();
    _prepareFirstFrame();
  }

  Future<void> _prepareFirstFrame() async {
    try {
      _hasCompletedOnboarding =
          await _preferences.getBool(_onboardingKey) ?? false;
    } catch (_) {
      _hasCompletedOnboarding = false;
    }
    await Future<void>.delayed(const Duration(milliseconds: 1900));
    if (mounted) setState(() => _splashFinished = true);
  }

  Future<void> _completeOnboarding() async {
    try {
      await _preferences.setBool(_onboardingKey, true);
    } catch (_) {
      // Keep this session moving even if the device cannot persist preferences.
    }
    if (mounted) setState(() => _hasCompletedOnboarding = true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, _) {
      final palette = StockPalette.forRole(_controller.business?.role);
      return MaterialApp(
        title: 'LE RAYON',
        debugShowCheckedModeBanner: false,
        theme: buildStockTheme(palette),
        home: AnimatedSwitcher(
          duration: const Duration(milliseconds: 420),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: _homeForStatus(),
        ),
      );
    },
  );

  Widget _homeForStatus() {
    if (!_splashFinished) return const StockSplashScreen();
    if (!_hasCompletedOnboarding) {
      return StockOnboardingScreen(onComplete: _completeOnboarding);
    }
    return switch (_controller.status) {
      AppStatus.loading => const StockLoadingScreen(),
      AppStatus.signedOut => LoginScreen(controller: _controller),
      AppStatus.ready => StockAppShell(controller: _controller),
      AppStatus.noBusiness => _NoBusinessScreen(onSignOut: _controller.signOut),
      AppStatus.connectionProblem => _ConnectionScreen(
        message: _controller.errorMessage ?? 'Connexion indisponible.',
        onRetry: _controller.bootstrap,
        onSignOut: _controller.signOut,
      ),
    };
  }
}

class _ConnectionScreen extends StatelessWidget {
  const _ConnectionScreen({
    required this.message,
    required this.onRetry,
    required this.onSignOut,
  });
  final String message;
  final Future<void> Function() onRetry;
  final Future<void> Function() onSignOut;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const StockLogo(size: 64),
              const SizedBox(height: 22),
              const Text(
                'LE RAYON ne peut pas joindre son serveur.',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: StockColors.muted),
              ),
              const SizedBox(height: 20),
              FilledButton(onPressed: onRetry, child: const Text('Réessayer')),
              TextButton(
                onPressed: onSignOut,
                child: const Text('Se déconnecter'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _NoBusinessScreen extends StatelessWidget {
  const _NoBusinessScreen({required this.onSignOut});
  final Future<void> Function() onSignOut;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const StockLogo(size: 64),
              const SizedBox(height: 20),
              const Text(
                'Aucune boutique liée à ce compte',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              const Text(
                'Demande à la personne responsable de t’ajouter à son espace LE RAYON.',
                textAlign: TextAlign.center,
                style: TextStyle(color: StockColors.muted),
              ),
              const SizedBox(height: 18),
              OutlinedButton(
                onPressed: onSignOut,
                child: const Text('Se déconnecter'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
