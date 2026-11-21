import 'package:car_rental_mobile/src/features/catalog/domain/availability_calendar.dart';
import 'package:car_rental_mobile/src/features/catalog/presentation/catalog_copy.dart';
import 'package:car_rental_mobile/src/features/catalog/presentation/catalog_format.dart';
import 'package:car_rental_mobile/src/shared/theme/app_tokens.dart';
import 'package:flutter/material.dart';

class AvailabilityCalendarView extends StatelessWidget {
  const AvailabilityCalendarView({
    required this.calendar,
    required this.today,
    required this.onMonthChange,
    this.selectionStart,
    this.selectionEnd,
    super.key,
  });

  final AvailabilityCalendar calendar;
  final DateTime today;
  final ValueChanged<String> onMonthChange;
  final DateTime? selectionStart;
  final DateTime? selectionEnd;

  DateTime get _month {
    final parts = calendar.month.split('-');
    return DateTime(int.parse(parts[0]), int.parse(parts[1]));
  }

  static String _monthKey(DateTime month) =>
      '${month.year}-${month.month.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = theme.extension<AppTokens>()!;
    if (calendar.carBlocked) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest.withValues(alpha: 0.4),
          border: Border.all(color: scheme.outline),
          borderRadius: BorderRadius.circular(tokens.radiusLg),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(
                Icons.location_on_outlined,
                size: 16,
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                CatalogCopy.blockReasonMessage(calendar.blockReason),
                style: TextStyle(color: scheme.onSurfaceVariant),
              ),
            ),
          ],
        ),
      );
    }
    final month = _month;
    final thisMonth = DateTime(today.year, today.month);
    final lastMonth = DateTime(today.year, today.month + 3);
    final isPast = !month.isAfter(thisMonth);
    final isMax = !month.isBefore(lastMonth);
    final todayOnly = DateTime(today.year, today.month, today.day);
    final offset = month.weekday % 7;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    formatMonthYear(month),
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 12,
                    runSpacing: 4,
                    children: [
                      _LegendDot(
                        color: tokens.success,
                        label: CatalogCopy.legendAvailable,
                      ),
                      _LegendDot(
                        color: scheme.error,
                        label: CatalogCopy.legendBooked,
                      ),
                      _LegendDot(
                        color: scheme.onSurfaceVariant.withValues(alpha: 0.4),
                        label: CatalogCopy.legendPast,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: CatalogCopy.previousMonth,
              onPressed: isPast
                  ? null
                  : () => onMonthChange(
                      _monthKey(DateTime(month.year, month.month - 1)),
                    ),
              icon: const Icon(Icons.chevron_left),
            ),
            IconButton(
              tooltip: CatalogCopy.nextMonth,
              onPressed: isMax
                  ? null
                  : () => onMonthChange(
                      _monthKey(DateTime(month.year, month.month + 1)),
                    ),
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
        if (isMax) ...[
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: tokens.warningSubtle,
              border: Border.all(
                color: tokens.warningSubtleForeground.withValues(alpha: 0.3),
              ),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              CatalogCopy.calendarLimit,
              style: TextStyle(
                fontSize: 12,
                color: tokens.warningSubtleForeground,
              ),
            ),
          ),
        ],
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 4,
          crossAxisSpacing: 4,
          children: [
            for (final initial in CatalogCopy.weekdayInitials)
              ExcludeSemantics(
                child: Center(
                  child: Text(
                    initial,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            for (var i = 0; i < offset; i++) const SizedBox.shrink(),
            for (final day in calendar.days)
              _DayCell(
                day: day,
                past: day.date.isBefore(todayOnly),
                start: selectionStart,
                end: selectionEnd,
              ),
          ],
        ),
        if (calendar.days.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Center(
              child: Text(
                CatalogCopy.calendarEmpty,
                textAlign: TextAlign.center,
                style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12),
              ),
            ),
          ),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label.toUpperCase(),
          style: TextStyle(
            fontSize: 10,
            letterSpacing: 0.8,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.past,
    required this.start,
    required this.end,
  });

  final DayAvailability day;
  final bool past;
  final DateTime? start;
  final DateTime? end;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = theme.extension<AppTokens>()!;
    final date = day.date;
    final isEdge =
        (start != null && date == start) || (end != null && date == end);
    final inRange =
        start != null &&
        end != null &&
        !date.isBefore(start!) &&
        !date.isAfter(end!);
    Color background;
    Color foreground;
    if (past) {
      background = scheme.surfaceContainerHighest;
      foreground = scheme.onSurfaceVariant;
    } else if (day.available) {
      background = tokens.successSubtle;
      foreground = tokens.successSubtleForeground;
    } else {
      background = tokens.dangerSubtle;
      foreground = tokens.dangerSubtleForeground;
    }
    if (inRange && !past && day.available) {
      background = isEdge ? scheme.primary : tokens.primarySubtle;
      foreground = isEdge ? scheme.onPrimary : tokens.primarySubtleForeground;
    }
    final status = past
        ? CatalogCopy.legendPast
        : day.available
        ? CatalogCopy.legendAvailable
        : CatalogCopy.legendBooked;
    return Semantics(
      label: '${formatDate(date)}: $status',
      excludeSemantics: true,
      child: Container(
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(6),
          border: !past && !day.available && inRange
              ? Border.all(color: scheme.error, width: 2)
              : null,
        ),
        alignment: Alignment.center,
        child: Text(
          '${date.day}',
          style: TextStyle(fontSize: 12, color: foreground),
        ),
      ),
    );
  }
}
