import 'package:intl/intl.dart';

DateTime startOfIsoWeek(DateTime date) {
  final weekday = date.weekday;
  return DateTime(date.year, date.month, date.day - (weekday - 1));
}

DateTime startOfMonth(DateTime date) => DateTime(date.year, date.month, 1);

/// Builds Monday-first calendar rows (each 7 cells) for [year]/[month].
/// Cells outside the month are `null`.
List<List<DateTime?>> buildMonthCalendarWeeks(int year, int month) {
  final firstDay = DateTime(year, month, 1);
  final daysInMonth = DateTime(year, month + 1, 0).day;
  final leadingNulls = firstDay.weekday - 1; // 0 for Mon .. 6 for Sun

  final cells = <DateTime?>[
    for (var i = 0; i < leadingNulls; i++) null,
    for (var day = 1; day <= daysInMonth; day++) DateTime(year, month, day),
  ];
  while (cells.length % 7 != 0) {
    cells.add(null);
  }

  return [for (var i = 0; i < cells.length; i += 7) cells.sublist(i, i + 7)];
}

/// Calendar date for an ISO weekday (`1` = Monday … `7` = Sunday) in [weekStart].
DateTime plannerDayDate(DateTime weekStart, int dayOfWeek) {
  final start = DateTime(weekStart.year, weekStart.month, weekStart.day);
  return start.add(Duration(days: dayOfWeek - 1));
}

/// True when the planner cell's calendar day is before local today.
bool isPastPlannerDay({
  required DateTime weekStart,
  required int dayOfWeek,
  DateTime? now,
}) {
  final current = now ?? DateTime.now();
  final today = DateTime(current.year, current.month, current.day);
  return plannerDayDate(weekStart, dayOfWeek).isBefore(today);
}

String formatWeekRange(DateTime weekStart, String localeName) {
  final weekEnd = weekStart.add(const Duration(days: 6));
  final dayFmt = DateFormat('d MMM', localeName);
  final yearFmt = DateFormat('d MMM yyyy', localeName);
  return '${dayFmt.format(weekStart)} – ${yearFmt.format(weekEnd)}';
}

String formatDayHeader(DateTime date, String localeName) {
  final formatted = DateFormat('EEEE d', localeName).format(date);
  if (formatted.isEmpty) return formatted;
  return formatted[0].toUpperCase() + formatted.substring(1);
}

String formatRecipeCreatedAt(DateTime date, String localeName) {
  return DateFormat('d MMM yyyy', localeName).format(date.toLocal());
}

String formatMonthYear(DateTime month, String localeName) {
  final formatted = DateFormat('MMMM yyyy', localeName).format(month);
  if (formatted.isEmpty) return formatted;
  return formatted[0].toUpperCase() + formatted.substring(1);
}

/// Short weekday label (Mon = 1 .. Sun = 7) without trailing punctuation.
String formatShortWeekday(int isoWeekday, String localeName) {
  // 2024-01-01 is a Monday.
  final sample = DateTime(2024, 1, isoWeekday);
  final raw = DateFormat.E(localeName).format(sample).replaceAll('.', '');
  if (raw.isEmpty) return raw;
  return raw[0].toUpperCase() + raw.substring(1);
}
