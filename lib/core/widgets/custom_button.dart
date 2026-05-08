import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.variant = AppButtonVariant.primary,
    this.icon,
    this.small = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final AppButtonVariant variant;
  final IconData? icon;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final child = loading
        ? SizedBox(
            height: small ? 16 : 20,
            width: small ? 16 : 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: variant == AppButtonVariant.primary
                  ? Colors.white
                  : AppColors.primary,
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: small ? 16 : 18),
                const SizedBox(width: 8),
              ],
              Text(label),
            ],
          );

    final padding = small
        ? const EdgeInsets.symmetric(horizontal: 16, vertical: 10)
        : const EdgeInsets.symmetric(horizontal: 24, vertical: 16);

    final minSize = small
        ? const Size(0, 36)
        : const Size(double.infinity, 52);

    switch (variant) {
      case AppButtonVariant.primary:
        return ElevatedButton(
          onPressed: loading ? null : onPressed,
          style: ElevatedButton.styleFrom(
            padding: padding,
            minimumSize: minSize,
          ),
          child: child,
        );
      case AppButtonVariant.outlined:
        return OutlinedButton(
          onPressed: loading ? null : onPressed,
          style: OutlinedButton.styleFrom(
            padding: padding,
            minimumSize: minSize,
          ),
          child: child,
        );
      case AppButtonVariant.text:
        return TextButton(
          onPressed: loading ? null : onPressed,
          child: child,
        );
      case AppButtonVariant.danger:
        return ElevatedButton(
          onPressed: loading ? null : onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.error,
            foregroundColor: Colors.white,
            padding: padding,
            minimumSize: minSize,
          ),
          child: child,
        );
    }
  }
}

enum AppButtonVariant { primary, outlined, text, danger }
