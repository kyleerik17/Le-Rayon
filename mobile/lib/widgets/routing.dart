import 'package:flutter/material.dart';

import '../core/theme/app_animations.dart';

Route<T> stockSlideRoute<T>({required Widget child}) {
  return StockAnimations.slideRoute(child: child);
}

Route<T> stockFadeRoute<T>({required Widget child}) {
  return StockAnimations.fadeRoute(child: child);
}
