import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Primary / secondary button with a built-in loading state.
/// [onPressed] is required, so a button can never be created without an action.
/// Pass `null` explicitly only to show a disabled button.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.secondary = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final bool secondary;

  @override
  Widget build(BuildContext context) {
    final VoidCallback? action = loading ? null : onPressed;
    final Widget child = loading
        ? SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: secondary ? AppColors.navy : Colors.white,
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[Icon(icon, size: 20), const SizedBox(width: 8)],
              Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
            ],
          );

    if (secondary) {
      return OutlinedButton(onPressed: action, child: child);
    }
    return FilledButton(
      onPressed: action,
      // While loading the button is disabled, but keeps its navy look so the spinner stays visible.
      style: loading
          ? FilledButton.styleFrom(
              disabledBackgroundColor: AppColors.navy,
              disabledForegroundColor: Colors.white,
            )
          : null,
      child: child,
    );
  }
}
