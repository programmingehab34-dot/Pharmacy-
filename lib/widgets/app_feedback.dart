import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_theme.dart';

enum AppFeedbackTone { success, error, warning, info }

/// Consistent, accessible messages for actions that happen outside a form.
///
/// The visual change on screen is always the primary feedback. These messages
/// add confirmation, explain failures and expose a useful next action when one
/// exists (for example, opening the cart after adding a product).
class AppFeedback {
  const AppFeedback._();

  static void success(
    BuildContext context,
    String message, {
    String? actionLabel,
    VoidCallback? onAction,
    Duration duration = const Duration(seconds: 4),
  }) {
    _show(
      context,
      message,
      tone: AppFeedbackTone.success,
      actionLabel: actionLabel,
      onAction: onAction,
      duration: duration,
    );
  }

  static void error(
    BuildContext context,
    String message, {
    String? actionLabel,
    VoidCallback? onAction,
    Duration duration = const Duration(seconds: 6),
  }) {
    _show(
      context,
      message,
      tone: AppFeedbackTone.error,
      actionLabel: actionLabel,
      onAction: onAction,
      duration: duration,
    );
  }

  static void warning(
    BuildContext context,
    String message, {
    String? actionLabel,
    VoidCallback? onAction,
    Duration duration = const Duration(seconds: 4),
  }) {
    _show(
      context,
      message,
      tone: AppFeedbackTone.warning,
      actionLabel: actionLabel,
      onAction: onAction,
      duration: duration,
    );
  }

  static void info(
    BuildContext context,
    String message, {
    String? actionLabel,
    VoidCallback? onAction,
    Duration duration = const Duration(seconds: 4),
  }) {
    _show(
      context,
      message,
      tone: AppFeedbackTone.info,
      actionLabel: actionLabel,
      onAction: onAction,
      duration: duration,
    );
  }

  static void _show(
    BuildContext context,
    String message, {
    required AppFeedbackTone tone,
    String? actionLabel,
    VoidCallback? onAction,
    required Duration duration,
  }) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;

    final (Color background, Color foreground, IconData icon) = switch (tone) {
      AppFeedbackTone.success => (
          AppColors.successText,
          Colors.white,
          Icons.check_circle_rounded,
        ),
      AppFeedbackTone.error => (
          AppColors.danger,
          Colors.white,
          Icons.error_rounded,
        ),
      AppFeedbackTone.warning => (
          AppColors.warningText,
          Colors.white,
          Icons.warning_amber_rounded,
        ),
      AppFeedbackTone.info => (
          AppColors.navy,
          Colors.white,
          Icons.info_rounded,
        ),
    };

    unawaited(switch (tone) {
      AppFeedbackTone.success => HapticFeedback.lightImpact(),
      AppFeedbackTone.error => HapticFeedback.mediumImpact(),
      AppFeedbackTone.warning => HapticFeedback.mediumImpact(),
      AppFeedbackTone.info => HapticFeedback.selectionClick(),
    });

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: background,
          elevation: 10,
          margin: const EdgeInsets.fromLTRB(16, 8, 16, 14),
          duration: duration,
          showCloseIcon: actionLabel == null || onAction == null,
          closeIconColor: foreground.withOpacity(0.85),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          content: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Icon(icon, color: foreground, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: TextStyle(
                    color: foreground,
                    fontSize: 13,
                    height: 1.45,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          action: actionLabel == null || onAction == null
              ? null
              : SnackBarAction(
                  label: actionLabel,
                  textColor: foreground,
                  onPressed: onAction,
                ),
        ),
      );
  }
}
