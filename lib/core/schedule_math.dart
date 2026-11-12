/// Pure date maths used to decide when the next reminder is due.
/// Kept free of Flutter/plugin imports so it can be unit tested.
library;

/// Next moment (device local time) at [minuteOfDay] that is strictly after
/// [now]. When [weekday] is given (1 = Monday … 7 = Sunday) only that weekday
/// matches.
DateTime? nextOccurrence({
  required DateTime now,
  required int minuteOfDay,
  int? weekday,
  int searchDays = 8,
}) {
  final int hour = (minuteOfDay ~/ 60) % 24;
  final int minute = minuteOfDay % 60;
  for (int i = 0; i < searchDays; i++) {
    final DateTime candidate =
        DateTime(now.year, now.month, now.day + i, hour, minute);
    if (!candidate.isAfter(now)) continue;
    if (weekday != null && candidate.weekday != weekday) continue;
    return candidate;
  }
  return null;
}

/// All reminder minutes of [date] for a medication using [weekdays]
/// (empty set means every day).
List<int> minutesForDay({
  required int weekdayOfDate,
  required List<int> minutes,
  required Set<int> weekdays,
}) {
  if (weekdays.isEmpty || weekdays.length >= 7 || weekdays.contains(weekdayOfDate)) {
    return List<int>.of(minutes)..sort();
  }
  return <int>[];
}

/// "1 saat 20 dakika" style difference, used for countdowns.
Duration untilNext(DateTime now, DateTime next) {
  final Duration diff = next.difference(now);
  return diff.isNegative ? Duration.zero : diff;
}
