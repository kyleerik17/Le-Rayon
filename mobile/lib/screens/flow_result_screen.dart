import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../core/theme/design_tokens.dart';
import '../widgets/routing.dart';

enum FlowResultKind { success, failure }

Future<void> showFlowResult(
  BuildContext context, {
  required FlowResultKind kind,
  required String title,
  required String message,
  String? detail,
  String? primaryLabel,
}) => Navigator.of(context).push<void>(
  stockSlideRoute<void>(
    child: FlowResultScreen(
      kind: kind,
      title: title,
      message: message,
      detail: detail,
      primaryLabel: primaryLabel,
    ),
  ),
);

class FlowResultScreen extends StatefulWidget {
  const FlowResultScreen({
    super.key,
    required this.kind,
    required this.title,
    required this.message,
    this.detail,
    this.primaryLabel,
  });

  final FlowResultKind kind;
  final String title;
  final String message;
  final String? detail;
  final String? primaryLabel;

  @override
  State<FlowResultScreen> createState() => _FlowResultScreenState();
}

class _FlowResultScreenState extends State<FlowResultScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: StockTokens.durationSlower,
  )..forward();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final success = widget.kind == FlowResultKind.success;
    final accent = Theme.of(context).colorScheme.primary;
    return Scaffold(
      backgroundColor: StockColors.paper,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(StockTokens.space28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, child) => Opacity(
                  opacity: Curves.easeOut.transform(_controller.value),
                  child: Transform.scale(
                    scale:
                        .88 +
                        .12 * Curves.easeOutBack.transform(_controller.value),
                    child: child,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: StockTokens.iconSize52 * 2,
                      height: StockTokens.iconSize52 * 2,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: StockTokens.opacity15),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        success
                            ? Icons.check_rounded
                            : Icons.error_outline_rounded,
                        size: StockTokens.iconSize52,
                        color: accent,
                      ),
                    ),
                    const SizedBox(height: StockTokens.space28),
                    Text(
                      widget.title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: StockTokens.fontSize26,
                        height: StockTokens.lineHeight11,
                        fontWeight: StockTokens.weight900,
                        letterSpacing: StockTokens.letterSpacingNegative08,
                      ),
                    ),
                    const SizedBox(height: StockTokens.space12),
                    Text(
                      widget.message,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: StockColors.inkSoft,
                        fontSize: StockTokens.fontSize14,
                        height: 1.5,
                      ),
                    ),
                    if (widget.detail != null) ...[
                      const SizedBox(height: StockTokens.space16),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(StockTokens.space12),
                        decoration: BoxDecoration(
                          color: StockColors.white,
                          borderRadius: BorderRadius.circular(StockTokens.radius14),
                          border: Border.all(color: StockColors.line),
                        ),
                        child: Text(
                          widget.detail!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: StockColors.muted,
                            fontSize: StockTokens.fontSize12,
                            height: 1.45,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: StockTokens.space28),
                    SizedBox(
                      width: double.infinity,
                      height: StockTokens.space52,
                      child: FilledButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: Text(
                          widget.primaryLabel ??
                              (success ? 'Continuer' : 'Retour au formulaire'),
                          style: const TextStyle(fontWeight: StockTokens.weight800),
                        ),
                      ),
                    ),
                    if (!success) ...[
                      const SizedBox(height: StockTokens.space8),
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Fermer'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
