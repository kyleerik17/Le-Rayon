import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'design_tokens.dart';

/// Reusable animation configurations for LE RAYON
abstract final class StockAnimations {
  // Page transitions
  static Route<T> slideRoute<T>({
    required Widget child,
    Offset begin = const Offset(.06, 0.0),
    Offset end = Offset.zero,
    Duration duration = const Duration(milliseconds: 320),
    Curve curve = Curves.easeOutCubic,
  }) {
    return PageRouteBuilder<T>(
      pageBuilder: (context, animation, secondaryAnimation) => child,
      transitionDuration: duration,
      reverseTransitionDuration: duration,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final tween = Tween(begin: begin, end: end);
        final curvedAnimation = CurvedAnimation(
          parent: animation,
          curve: curve,
        );
        return FadeTransition(
          opacity: curvedAnimation,
          child: SlideTransition(
            position: tween.animate(curvedAnimation),
            child: child,
          ),
        );
      },
    );
  }

  static Route<T> fadeRoute<T>({
    required Widget child,
    Duration duration = StockTokens.durationNormal,
    Curve curve = Curves.easeOut,
  }) {
    return PageRouteBuilder<T>(
      pageBuilder: (context, animation, secondaryAnimation) => child,
      transitionDuration: duration,
      reverseTransitionDuration: duration,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return FadeTransition(opacity: animation, child: child);
      },
    );
  }
}

/// Extension to easily add animations to widgets
extension AnimateWidget on Widget {
  Widget animateListItem({Duration delay = Duration.zero}) {
    return this
        .animate(delay: delay)
        .slide(
          begin: const Offset(0, 0.15),
          end: Offset.zero,
          duration: StockTokens.durationFast,
          curve: Curves.easeOut,
        )
        .fadeIn(duration: StockTokens.durationFast);
  }

  Widget animateCard({Duration delay = Duration.zero}) {
    return this
        .animate(delay: delay)
        .scale(
          begin: const Offset(0.97, 0.97),
          end: const Offset(1.0, 1.0),
          duration: StockTokens.durationFast,
          curve: Curves.easeOut,
        )
        .fadeIn(duration: StockTokens.durationFast);
  }

  Widget animateFadeIn({Duration delay = Duration.zero}) {
    return this
        .animate(delay: delay)
        .fadeIn(duration: StockTokens.durationFast, curve: Curves.easeOut);
  }

  Widget animateSlideUp({Duration delay = Duration.zero}) {
    return this
        .animate(delay: delay)
        .slide(
          begin: const Offset(0, 0.3),
          end: Offset.zero,
          duration: StockTokens.durationNormal,
          curve: Curves.easeOut,
        )
        .fadeIn(duration: StockTokens.durationNormal);
  }

  Widget animateBounce() {
    return this.animate().scale(
      begin: const Offset(0.0, 0.0),
      end: const Offset(1.0, 1.0),
      duration: StockTokens.durationNormal,
      curve: Curves.easeOutBack,
    );
  }

  Widget animatePulse() {
    return this
        .animate()
        .scale(
          begin: const Offset(1.0, 1.0),
          end: const Offset(1.03, 1.03),
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeInOut,
        )
        .then()
        .scale(
          begin: const Offset(1.03, 1.03),
          end: const Offset(1.0, 1.0),
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeInOut,
        );
  }
}
