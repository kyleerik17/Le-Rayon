import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../core/theme/design_tokens.dart';
import '../widgets/stock_widgets.dart';

class StockSplashScreen extends StatelessWidget {
  const StockSplashScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: StockColors.paper,
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const StockLogo(size: 184),
              const SizedBox(height: StockTokens.space24),
              const Text(
                'LE RAYON',
                style: TextStyle(
                  color: StockColors.ink,
                  fontSize: 28,
                  fontWeight: StockTokens.weight800,
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: StockTokens.space8),
              Text(
                'Ton stock, simplement.',
                style: TextStyle(
                  color: StockColors.muted,
                  fontSize: StockTokens.fontSize14,
                  letterSpacing: .2,
                ),
              ),
              const SizedBox(height: StockTokens.space40),
              SizedBox(
                width: 116,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(StockTokens.radius99),
                  child: LinearProgressIndicator(
                    minHeight: 2,
                    backgroundColor: StockColors.line,
                    color: StockColors.accent,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class StockOnboardingScreen extends StatefulWidget {
  const StockOnboardingScreen({super.key, required this.onComplete});

  final Future<void> Function() onComplete;

  @override
  State<StockOnboardingScreen> createState() => _StockOnboardingScreenState();
}

class _StockOnboardingScreenState extends State<StockOnboardingScreen> {
  static const _stories = <_OnboardingStory>[
    _OnboardingStory(
      eyebrow: 'GESTION DE STOCK',
      title: 'Ton stock,\nen un coup d’œil.',
      body:
          'Les quantités et les alertes essentielles, réunies au même endroit.',
      label: 'VISIBILITÉ',
      icon: Icons.inventory_2_outlined,
      color: StockColors.cardPink,
    ),
    _OnboardingStory(
      eyebrow: 'SUIVI SIMPLE',
      title: 'Chaque mouvement\nreste clair.',
      body:
          'Enregistre les entrées et les ventes, puis retrouve leur historique.',
      label: 'HISTORIQUE',
      icon: Icons.history_rounded,
      color: StockColors.cardLavender,
    ),
    _OnboardingStory(
      eyebrow: 'AGIR AU BON MOMENT',
      title: 'Anticipe les\nruptures.',
      body: 'Repère les produits à réapprovisionner avant qu’ils ne manquent.',
      label: 'ALERTES DE STOCK',
      icon: Icons.notifications_active_outlined,
      color: StockColors.cardMint,
    ),
  ];

  late final PageController _pages = PageController();
  int _index = 0;
  bool _finishing = false;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _advance() async {
    if (_index < _stories.length - 1) {
      await _pages.nextPage(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
      return;
    }
    await _finish();
  }

  Future<void> _finish() async {
    if (_finishing) return;
    setState(() => _finishing = true);
    await widget.onComplete();
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            StockTokens.space24,
            StockTokens.space12,
            StockTokens.space24,
            StockTokens.space16,
          ),
          child: Column(
            children: [
              Row(
                children: [
                  const StockLogo(size: 34),
                  const SizedBox(width: StockTokens.space8),
                  const Text(
                    'LE RAYON',
                    style: TextStyle(
                      fontSize: StockTokens.fontSize15,
                      fontWeight: StockTokens.weight800,
                      letterSpacing: -.35,
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: _finishing ? null : _finish,
                    child: const Text('Passer'),
                  ),
                ],
              ),
              Expanded(
                child: PageView.builder(
                  controller: _pages,
                  itemCount: _stories.length,
                  onPageChanged: (index) => setState(() => _index = index),
                  itemBuilder: (context, index) {
                    final story = _stories[index];
                    return Padding(
                      padding: const EdgeInsets.only(top: 12, bottom: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Center(
                              child: _OnboardingVisual(story: story),
                            ),
                          ),
                          Text(
                            story.eyebrow,
                            style: TextStyle(
                              color: accent,
                              fontSize: StockTokens.fontSize11,
                              fontWeight: StockTokens.weight800,
                              letterSpacing: 1.1,
                            ),
                          ),
                          const SizedBox(height: StockTokens.space8),
                          Text(
                            story.title,
                            style: const TextStyle(
                              fontSize: 34,
                              height: 1.06,
                              fontWeight: StockTokens.weight800,
                              letterSpacing: -1.1,
                            ),
                          ),
                          const SizedBox(height: StockTokens.space12),
                          Text(
                            story.body,
                            style: const TextStyle(
                              color: StockColors.muted,
                              fontSize: StockTokens.fontSize14,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              Row(
                children: [
                  ...List.generate(
                    _stories.length,
                    (index) => AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      margin: const EdgeInsets.only(right: 6),
                      width: index == _index ? 22 : 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: index == _index ? accent : StockColors.line,
                        borderRadius: BorderRadius.circular(
                          StockTokens.radius99,
                        ),
                      ),
                    ),
                  ),
                  const Spacer(),
                  FilledButton.icon(
                    onPressed: _finishing ? null : _advance,
                    icon: Icon(
                      _index == _stories.length - 1
                          ? Icons.arrow_forward_rounded
                          : Icons.east_rounded,
                    ),
                    label: Text(
                      _finishing
                          ? 'Préparation…'
                          : _index == _stories.length - 1
                          ? 'Commencer'
                          : 'Continuer',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OnboardingStory {
  const _OnboardingStory({
    required this.eyebrow,
    required this.title,
    required this.body,
    required this.label,
    required this.icon,
    required this.color,
  });

  final String eyebrow;
  final String title;
  final String body;
  final String label;
  final IconData icon;
  final Color color;
}

class _OnboardingVisual extends StatelessWidget {
  const _OnboardingVisual({required this.story});

  final _OnboardingStory story;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 300, maxHeight: 300),
    child: AspectRatio(
      aspectRatio: 1,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: story.color,
          borderRadius: BorderRadius.circular(36),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned(
              top: 28,
              right: 28,
              child: Icon(
                Icons.circle,
                size: 22,
                color: StockColors.white.withValues(alpha: .72),
              ),
            ),
            Positioned(
              bottom: 38,
              left: 36,
              child: Icon(
                Icons.circle,
                size: 12,
                color: StockColors.white.withValues(alpha: .68),
              ),
            ),
            Container(
              width: 116,
              height: 116,
              decoration: BoxDecoration(
                color: StockColors.white,
                borderRadius: BorderRadius.circular(32),
                boxShadow: [
                  BoxShadow(
                    color: StockColors.ink.withValues(alpha: .08),
                    blurRadius: 24,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: Icon(story.icon, size: 48, color: StockColors.ink),
            ),
            Positioned(
              bottom: 24,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: StockColors.white,
                  borderRadius: BorderRadius.circular(StockTokens.radius99),
                ),
                child: Text(
                  story.label,
                  style: const TextStyle(
                    color: StockColors.ink,
                    fontSize: StockTokens.fontSize10,
                    fontWeight: StockTokens.weight800,
                    letterSpacing: .6,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
