import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:vibration/vibration.dart';

import '../core/theme/app_theme.dart';
import '../core/theme/design_tokens.dart';
import '../core/theme/app_animations.dart';

// ========== STYLED BUTTON ==========

class StockButton extends StatelessWidget {
  const StockButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.variant = StockButtonVariant.filled,
    this.size = StockButtonSize.medium,
    this.isFullWidth = false,
    this.isLoading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final StockButtonVariant variant;
  final StockButtonSize size;
  final bool isFullWidth;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final enabled = onPressed != null && !isLoading;

    Widget buttonChild = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (isLoading)
          SizedBox(
            width: size.iconSize,
            height: size.iconSize,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: _foregroundColor(context),
            ),
          )
        else ...[
          if (icon != null) ...[
            Icon(icon, size: size.iconSize),
            const SizedBox(width: StockTokens.space8),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: size.fontSize,
              fontWeight: StockTokens.weight800,
            ),
          ),
        ],
      ],
    );

    final button = SizedBox(
      width: isFullWidth ? double.infinity : null,
      height: size.height,
      child: _buildButton(context, accent, enabled, buttonChild),
    );

    return GestureDetector(
      onTapDown: enabled ? (_) => _triggerHaptic() : null,
      onTap: enabled ? onPressed : null,
      child: button.animate().then(duration: StockTokens.durationFast),
    );
  }

  Color _foregroundColor(BuildContext context) {
    return variant == StockButtonVariant.filled
        ? StockColors.white
        : Theme.of(context).colorScheme.primary;
  }

  void _triggerHaptic() {
    Vibration.hasVibrator().then((hasVibrator) {
      if (hasVibrator == true) {
        Vibration.vibrate(duration: 10);
      }
    });
  }

  Widget _buildButton(
    BuildContext context,
    Color accent,
    bool enabled,
    Widget child,
  ) {
    switch (variant) {
      case StockButtonVariant.filled:
        return FilledButton(
          onPressed: null,
          style: FilledButton.styleFrom(
            backgroundColor: enabled ? accent : StockColors.line,
            foregroundColor: _foregroundColor(context),
            disabledBackgroundColor: StockColors.line,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(StockTokens.radius16),
            ),
          ),
          child: child,
        );
      case StockButtonVariant.outlined:
        return OutlinedButton(
          onPressed: null,
          style: OutlinedButton.styleFrom(
            foregroundColor: accent,
            side: BorderSide(color: enabled ? accent : StockColors.line),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(StockTokens.radius16),
            ),
          ),
          child: child,
        );
      case StockButtonVariant.text:
        return TextButton(
          onPressed: null,
          style: TextButton.styleFrom(foregroundColor: accent),
          child: child,
        );
    }
  }
}

enum StockButtonVariant { filled, outlined, text }

enum StockButtonSize {
  small(
    height: 40,
    fontSize: StockTokens.fontSize13,
    iconSize: StockTokens.iconSize16,
  ),
  medium(
    height: 50,
    fontSize: StockTokens.fontSize15,
    iconSize: StockTokens.iconSize20,
  ),
  large(
    height: 56,
    fontSize: StockTokens.fontSize17,
    iconSize: StockTokens.iconSize24,
  );

  const StockButtonSize({
    required this.height,
    required this.fontSize,
    required this.iconSize,
  });

  final double height;
  final double fontSize;
  final double iconSize;
}

// ========== STYLED CARD ==========

class StockCard extends StatelessWidget {
  const StockCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.onTap,
    this.onLongPress,
    this.backgroundColor,
    this.borderRadius,
    this.enableAnimation = true,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final Color? backgroundColor;
  final double? borderRadius;
  final bool enableAnimation;

  @override
  Widget build(BuildContext context) {
    final card = Container(
      margin: margin ?? EdgeInsets.zero,
      decoration: BoxDecoration(
        color: backgroundColor ?? StockColors.white,
        borderRadius: BorderRadius.circular(
          borderRadius ?? StockTokens.radius20,
        ),
        border: Border.all(color: StockColors.line),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(
          borderRadius ?? StockTokens.radius20,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            onLongPress: onLongPress,
            borderRadius: BorderRadius.circular(
              borderRadius ?? StockTokens.radius20,
            ),
            child: Padding(
              padding: padding ?? const EdgeInsets.all(StockTokens.space16),
              child: child,
            ),
          ),
        ),
      ),
    );

    if (enableAnimation) {
      return card.animateCard();
    }
    return card;
  }
}

class StockFormSection extends StatelessWidget {
  const StockFormSection({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.accent = StockColors.lavender,
  });

  final String title;
  final String? subtitle;
  final Widget child;
  final Color accent;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(StockTokens.space16),
    decoration: BoxDecoration(
      color: StockColors.white,
      borderRadius: BorderRadius.circular(StockTokens.radius22),
      border: Border.all(color: StockColors.line),
      boxShadow: [
        BoxShadow(
          color: StockColors.ink.withValues(alpha: .035),
          blurRadius: 14,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: accent,
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            const SizedBox(width: StockTokens.space8),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  color: StockColors.ink,
                  fontSize: StockTokens.fontSize15,
                  fontWeight: StockTokens.weight800,
                ),
              ),
            ),
          ],
        ),
        if (subtitle != null) ...[
          const SizedBox(height: StockTokens.space4),
          Text(
            subtitle!,
            style: const TextStyle(
              color: StockColors.muted,
              fontSize: StockTokens.fontSize12,
              height: 1.4,
            ),
          ),
        ],
        const SizedBox(height: StockTokens.space16),
        child,
      ],
    ),
  );
}

// ========== STYLED TEXT FIELD ==========

class StockTextField extends StatefulWidget {
  const StockTextField({
    super.key,
    required this.label,
    this.controller,
    this.hint,
    this.prefixIcon,
    this.suffixIcon,
    this.onSuffixIconPressed,
    this.obscureText = false,
    this.onChanged,
    this.validator,
    this.keyboardType,
    this.textInputAction,
    this.onFieldSubmitted,
    this.enabled = true,
    this.maxLines = 1,
    this.errorText,
  });

  final String label;
  final TextEditingController? controller;
  final String? hint;
  final IconData? prefixIcon;
  final IconData? suffixIcon;
  final VoidCallback? onSuffixIconPressed;
  final bool obscureText;
  final ValueChanged<String>? onChanged;
  final FormFieldValidator<String>? validator;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onFieldSubmitted;
  final bool enabled;
  final int maxLines;
  final String? errorText;

  @override
  State<StockTextField> createState() => _StockTextFieldState();
}

class _StockTextFieldState extends State<StockTextField> {
  bool _isFocused = false;
  bool _showPassword = false;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final hasError = widget.errorText != null;

    return Focus(
      onFocusChange: (hasFocus) {
        setState(() => _isFocused = hasFocus);
      },
      child: TextFormField(
        controller: widget.controller,
        obscureText: widget.obscureText && !_showPassword,
        onChanged: widget.onChanged,
        validator: widget.validator,
        keyboardType: widget.keyboardType,
        textInputAction: widget.textInputAction,
        onFieldSubmitted: widget.onFieldSubmitted,
        enabled: widget.enabled,
        maxLines: widget.maxLines,
        decoration: InputDecoration(
          labelText: widget.label,
          hintText: widget.hint,
          prefixIcon: widget.prefixIcon != null
              ? Icon(
                  widget.prefixIcon,
                  color: _isFocused ? accent : StockColors.muted,
                )
              : null,
          suffixIcon: widget.suffixIcon != null
              ? IconButton(
                  onPressed:
                      widget.onSuffixIconPressed ??
                      (widget.obscureText
                          ? () => setState(() => _showPassword = !_showPassword)
                          : null),
                  icon: Icon(
                    widget.obscureText
                        ? (_showPassword
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined)
                        : widget.suffixIcon,
                    color: StockColors.muted,
                  ),
                )
              : null,
          errorText: widget.errorText,
          filled: true,
          fillColor: widget.enabled ? StockColors.white : StockColors.cardMuted,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(StockTokens.radius14),
            borderSide: BorderSide(
              color: hasError ? Colors.red : StockColors.line,
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(StockTokens.radius14),
            borderSide: BorderSide(
              color: hasError ? Colors.red : StockColors.line,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(StockTokens.radius14),
            borderSide: BorderSide(
              color: hasError ? Colors.red : accent,
              width: 1.7,
            ),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: StockTokens.space16,
            vertical: StockTokens.space12,
          ),
        ),
      ),
    );
  }
}

// ========== STYLED SNACKBAR ==========

class StockSnackBar {
  static void show(
    BuildContext context, {
    required String message,
    StockSnackBarType type = StockSnackBarType.info,
    String? actionLabel,
    VoidCallback? onAction,
    Duration duration = const Duration(seconds: 3),
  }) {
    final color = _typeColor(type);
    final icon = _typeIcon(type);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(icon, color: color, size: StockTokens.iconSize20),
            const SizedBox(width: StockTokens.space12),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  color: StockColors.white,
                  fontWeight: StockTokens.weight600,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: _backgroundColor(type),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(StockTokens.radius14),
        ),
        duration: duration,
        action: actionLabel != null && onAction != null
            ? SnackBarAction(
                label: actionLabel,
                textColor: StockColors.white,
                onPressed: onAction,
              )
            : null,
      ),
    );
  }

  static Color _typeColor(StockSnackBarType type) {
    switch (type) {
      case StockSnackBarType.success:
        return StockColors.success;
      case StockSnackBarType.error:
        return StockColors.error;
      case StockSnackBarType.warning:
        return StockColors.warning;
      case StockSnackBarType.info:
        return StockColors.info;
    }
  }

  static IconData _typeIcon(StockSnackBarType type) {
    switch (type) {
      case StockSnackBarType.success:
        return Icons.check_circle_rounded;
      case StockSnackBarType.error:
        return Icons.error_rounded;
      case StockSnackBarType.warning:
        return Icons.warning_rounded;
      case StockSnackBarType.info:
        return Icons.info_rounded;
    }
  }

  static Color _backgroundColor(StockSnackBarType _) {
    return StockColors.ink;
  }
}

enum StockSnackBarType { success, error, warning, info }

// ========== SKELETON LOADER ==========

class StockSkeleton extends StatelessWidget {
  const StockSkeleton({
    super.key,
    required this.child,
    this.baseColor,
    this.highlightColor,
  });

  final Widget child;
  final Color? baseColor;
  final Color? highlightColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: baseColor ?? StockColors.cardMuted,
        borderRadius: BorderRadius.circular(StockTokens.radius8),
      ),
      child: child,
    );
  }
}

class StockSkeletonCard extends StatelessWidget {
  const StockSkeletonCard({super.key});

  @override
  Widget build(BuildContext context) {
    return StockCard(
      padding: const EdgeInsets.all(StockTokens.space16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              StockSkeleton(
                child: const SizedBox(
                  width: StockTokens.iconSize40,
                  height: StockTokens.iconSize40,
                ),
              ),
              const SizedBox(width: StockTokens.space12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    StockSkeleton(
                      child: Container(
                        height: StockTokens.space16,
                        width: double.infinity,
                      ),
                    ),
                    const SizedBox(height: StockTokens.space8),
                    StockSkeleton(
                      child: Container(height: StockTokens.space12, width: 100),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: StockTokens.space16),
          StockSkeleton(
            child: Container(
              height: StockTokens.space8,
              width: double.infinity,
            ),
          ),
        ],
      ),
    );
  }
}
