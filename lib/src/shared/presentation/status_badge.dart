import 'package:car_rental_mobile/src/shared/theme/app_tokens.dart';
import 'package:flutter/material.dart';

enum BadgeTone { warning, info, success, danger, neutral }

class StatusBadge extends StatelessWidget {
  const StatusBadge({required this.label, required this.tone, super.key});

  final String label;
  final BadgeTone tone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = theme.extension<AppTokens>()!;
    final (background, foreground) = switch (tone) {
      BadgeTone.warning => (
        tokens.warningSubtle,
        tokens.warningSubtleForeground,
      ),
      BadgeTone.info => (tokens.primarySubtle, tokens.primarySubtleForeground),
      BadgeTone.success => (
        tokens.successSubtle,
        tokens.successSubtleForeground,
      ),
      BadgeTone.danger => (tokens.dangerSubtle, tokens.dangerSubtleForeground),
      BadgeTone.neutral => (
        scheme.surfaceContainerHighest,
        scheme.onSurfaceVariant,
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: foreground,
        ),
      ),
    );
  }
}
