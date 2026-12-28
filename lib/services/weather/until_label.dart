import 'package:intl/intl.dart';

/// Builds a human-friendly "until" label by scanning a chronological list
/// until the status changes (as defined by [isSameAsCurrent]).
///
/// Returns one of:
/// - until ⟨time⟩
/// - tomorrow until ⟨time⟩
/// - until ⟨Weekday⟩ ⟨time⟩
/// - Rest of the day (when no change within today)
String? buildUntilLabel<T>({
  required List<T> items,
  required DateTime Function(T) getTime,
  required bool Function(T) isSameAsCurrent,
  required DateTime reference,
  required String restOfDay,
  required String Function(String) until,
  required String tomorrow,
  required String Function(String, String) untilWithWeekday,
}) {
  if (items.isEmpty) return null;
  int i = 0;
  while (i < items.length && isSameAsCurrent(items[i])) {
    i++;
  }
  final endOfToday = DateTime(
    reference.year,
    reference.month,
    reference.day,
    23,
    59,
  );
  if (i >= items.length) {
    if (getTime(items.last).isBefore(endOfToday)) return restOfDay;
    return restOfDay;
  }
  final t = getTime(items[i]);
  final timeLabel = DateFormat('h a').format(t).toLowerCase();
  if (t.isBefore(endOfToday)) {
    return until(timeLabel);
  }
  final tomorrowDate = DateTime(
    reference.year,
    reference.month,
    reference.day + 1,
  );
  if (t.year == tomorrowDate.year &&
      t.month == tomorrowDate.month &&
      t.day == tomorrowDate.day) {
    return '$tomorrow ${until(timeLabel)}';
  }
  final dow = DateFormat('EEE').format(t);
  return untilWithWeekday(dow, timeLabel);
}
