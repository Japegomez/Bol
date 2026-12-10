import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meal_planner/core/locale/l10n_extension.dart';
import 'package:meal_planner/core/utils/date_utils.dart';
import 'package:meal_planner/features/planner/presentation/planner_provider.dart';

/// Shows a month calendar sheet where days with planned meals are highlighted.
/// Returns the ISO week start (`Monday`) of the tapped day, or `null` if
/// dismissed.
Future<DateTime?> showPlannerMonthPickerSheet({
  required BuildContext context,
  required DateTime selectedWeekStart,
}) {
  return showModalBottomSheet<DateTime>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) =>
        _PlannerMonthPickerSheet(selectedWeekStart: selectedWeekStart),
  );
}

class _PlannerMonthPickerSheet extends ConsumerStatefulWidget {
  const _PlannerMonthPickerSheet({required this.selectedWeekStart});

  final DateTime selectedWeekStart;

  @override
  ConsumerState<_PlannerMonthPickerSheet> createState() =>
      _PlannerMonthPickerSheetState();
}

class _PlannerMonthPickerSheetState
    extends ConsumerState<_PlannerMonthPickerSheet> {
  static const int _fixedWeekRowCount = 6;
  static const List<DateTime?> _emptyWeek = <DateTime?>[
    null,
    null,
    null,
    null,
    null,
    null,
    null,
  ];

  late DateTime _displayedMonth;

  @override
  void initState() {
    super.initState();
    // Use Thursday of the ISO week so weeks spanning a month boundary open
    // on the month containing the majority of their days.
    final anchor = widget.selectedWeekStart.add(const Duration(days: 3));
    _displayedMonth = startOfMonth(anchor);
  }

  void _shiftMonth(int delta) {
    setState(() {
      _displayedMonth = DateTime(
        _displayedMonth.year,
        _displayedMonth.month + delta,
        1,
      );
    });
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final localeName = Localizations.localeOf(context).languageCode;
    final plannedAsync = ref.watch(
      plannedDatesForMonthProvider(_displayedMonth),
    );
    final plannedDates = plannedAsync.valueOrNull ?? const <DateTime>{};

    final monthWeeks = buildMonthCalendarWeeks(
      _displayedMonth.year,
      _displayedMonth.month,
    );
    final weeks = <List<DateTime?>>[
      ...monthWeeks,
      for (var i = monthWeeks.length; i < _fixedWeekRowCount; i++) _emptyWeek,
    ];
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final selectedWeek = startOfIsoWeek(widget.selectedWeekStart);

    return SafeArea(
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.chevron_left),
                      tooltip: l10n.previousMonthTooltip,
                      onPressed: () => _shiftMonth(-1),
                    ),
                    Expanded(
                      child: Text(
                        formatMonthYear(_displayedMonth, localeName),
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.chevron_right),
                      tooltip: l10n.nextMonthTooltip,
                      onPressed: () => _shiftMonth(1),
                    ),
                  ],
                ),
                SizedBox(
                  height: 2,
                  child: plannedAsync.isLoading
                      ? const LinearProgressIndicator()
                      : null,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    for (var weekday = 1; weekday <= 7; weekday++)
                      Expanded(
                        child: Text(
                          formatShortWeekday(weekday, localeName),
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          softWrap: false,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                for (final week in weeks)
                  _CalendarWeekRow(
                    week: week,
                    selectedWeekStart: selectedWeek,
                    today: today,
                    plannedDates: plannedDates,
                    isSameDay: _isSameDay,
                    onSelectDay: (day) {
                      Navigator.of(context).pop(startOfIsoWeek(day));
                    },
                  ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: colorScheme.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.plannerPlannedDayLegend,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.of(context).pop(startOfIsoWeek(today));
                      },
                      child: Text(l10n.today),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CalendarWeekRow extends StatelessWidget {
  const _CalendarWeekRow({
    required this.week,
    required this.selectedWeekStart,
    required this.today,
    required this.plannedDates,
    required this.isSameDay,
    required this.onSelectDay,
  });

  final List<DateTime?> week;
  final DateTime selectedWeekStart;
  final DateTime today;
  final Set<DateTime> plannedDates;
  final bool Function(DateTime a, DateTime b) isSameDay;
  final ValueChanged<DateTime> onSelectDay;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final firstNonNull = week.whereType<DateTime>().firstOrNull;
    final isSelectedWeek =
        firstNonNull != null &&
        startOfIsoWeek(firstNonNull) == selectedWeekStart;

    return Container(
      height: 44,
      margin: const EdgeInsets.symmetric(vertical: 2),
      decoration: isSelectedWeek
          ? BoxDecoration(
              color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(12),
            )
          : null,
      child: Row(
        children: [
          for (final day in week)
            Expanded(
              child: day == null
                  ? const SizedBox.expand()
                  : _CalendarDayCell(
                      day: day,
                      isToday: isSameDay(day, today),
                      isPlanned: plannedDates.contains(day),
                      onTap: () => onSelectDay(day),
                    ),
            ),
        ],
      ),
    );
  }
}

class _CalendarDayCell extends StatelessWidget {
  const _CalendarDayCell({
    required this.day,
    required this.isToday,
    required this.isPlanned,
    required this.onTap,
  });

  final DateTime day;
  final bool isToday;
  final bool isPlanned;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final backgroundColor = isPlanned ? colorScheme.primaryContainer : null;
    final textColor = isPlanned
        ? colorScheme.onPrimaryContainer
        : isToday
        ? colorScheme.primary
        : colorScheme.onSurface;

    return Padding(
      padding: const EdgeInsets.all(2),
      child: Material(
        color: backgroundColor ?? Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: isToday
              ? BorderSide(color: colorScheme.primary, width: 1.6)
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 40,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '${day.day}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: textColor,
                    fontWeight: (isPlanned || isToday)
                        ? FontWeight.w700
                        : FontWeight.w400,
                  ),
                ),
                const SizedBox(height: 2),
                Container(
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(
                    color: isPlanned ? colorScheme.primary : Colors.transparent,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
