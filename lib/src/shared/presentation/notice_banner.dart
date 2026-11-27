import 'package:car_rental_mobile/src/shared/theme/app_tokens.dart';
import 'package:flutter/material.dart';

enum NoticeTone { success, error }

enum NoticeLayout { card, bar }

@immutable
class ResultNote {
  const ResultNote.success(this.message)
    : tone = NoticeTone.success,
      title = null;

  const ResultNote.error(this.message, {this.title}) : tone = NoticeTone.error;

  final NoticeTone tone;
  final String? title;
  final String message;
}

class NoticeBanner extends StatelessWidget {
  const NoticeBanner({
    required this.message,
    this.tone = NoticeTone.error,
    this.title,
    this.layout = NoticeLayout.card,
    this.onDismiss,
    this.dismissLabel = 'Dismiss',
    super.key,
  });

  const NoticeBanner.error({
    required this.message,
    this.title,
    this.layout = NoticeLayout.card,
    this.onDismiss,
    this.dismissLabel = 'Dismiss',
    super.key,
  }) : tone = NoticeTone.error;

  const NoticeBanner.success({required this.message, super.key})
    : tone = NoticeTone.success,
      title = null,
      layout = NoticeLayout.card,
      onDismiss = null,
      dismissLabel = 'Dismiss';

  static Widget forNote(ResultNote note) => note.tone == NoticeTone.success
      ? NoticeBanner.success(message: note.message)
      : NoticeBanner.error(title: note.title, message: note.message);

  final String message;
  final NoticeTone tone;
  final String? title;
  final NoticeLayout layout;
  final VoidCallback? onDismiss;
  final String dismissLabel;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<AppTokens>()!;
    final success = tone == NoticeTone.success;
    final color = success
        ? tokens.successSubtleForeground
        : tokens.dangerSubtleForeground;
    final background = success ? tokens.successSubtle : tokens.dangerSubtle;
    final icon = success ? Icons.check_circle_outline : Icons.error_outline;
    return switch (layout) {
      NoticeLayout.card => _card(tokens, color, background, icon, success),
      NoticeLayout.bar => _bar(tokens, color, background, icon),
    };
  }

  Widget _card(
    AppTokens tokens,
    Color color,
    Color background,
    IconData icon,
    bool success,
  ) {
    return Semantics(
      liveRegion: true,
      container: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: background,
          border: Border.all(color: color.withValues(alpha: 0.3)),
          borderRadius: BorderRadius.circular(tokens.radiusMd),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (title != null)
                    Text(
                      title!,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: color,
                      ),
                    ),
                  Text(
                    message,
                    style: TextStyle(
                      color: color,
                      fontWeight: success ? FontWeight.w600 : null,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bar(AppTokens tokens, Color color, Color background, IconData icon) {
    return Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(tokens.radiusLg),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Padding(
          padding: const EdgeInsets.only(left: 16, top: 4, bottom: 4),
          child: Row(
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    message,
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.w500,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
              if (onDismiss != null)
                IconButton(
                  onPressed: onDismiss,
                  tooltip: dismissLabel,
                  icon: Icon(Icons.close, color: color, size: 18),
                )
              else
                const SizedBox(width: 16),
            ],
          ),
        ),
      ),
    );
  }
}
