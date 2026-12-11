import 'package:flutter/material.dart';

import '../core/app_theme.dart';

/// Shared confirmation dialog with a clear icon, readable copy and a single
/// strong action. Used for destructive or irreversible steps so every popup in
/// the app has the same premium, predictable look.
class AppDialogs {
  const AppDialogs._();

  static Future<bool> confirm(
    BuildContext context, {
    required String title,
    required String message,
    required IconData icon,
    String confirmLabel = 'تأكيد',
    String cancelLabel = 'رجوع',
    Color tone = AppColors.danger,
    Color? softColor,
    Color? confirmBackground,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) => AlertDialog(
        icon: Container(
          width: 58,
          height: 58,
          decoration: BoxDecoration(
            color: softColor ?? tone.withOpacity(0.12),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: tone, size: 29),
        ),
        title: Text(title),
        content: Text(message, style: const TextStyle(height: 1.65)),
        actionsPadding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(cancelLabel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: confirmBackground ?? tone,
              foregroundColor: Colors.white,
              minimumSize: const Size(0, 44),
              padding: const EdgeInsets.symmetric(horizontal: 18),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    return result == true;
  }
}
