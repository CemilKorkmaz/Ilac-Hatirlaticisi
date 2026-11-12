/// Small, dependency-free formatting helpers.
library;

String formatMinuteOfDay(
  int minuteOfDay, {
  required bool use24Hour,
  required bool isTurkish,
}) {
  final int hour = (minuteOfDay ~/ 60) % 24;
  final int minute = minuteOfDay % 60;
  final String mm = minute.toString().padLeft(2, '0');
  if (use24Hour) {
    return '${hour.toString().padLeft(2, '0')}:$mm';
  }
  final int hour12 = hour % 12 == 0 ? 12 : hour % 12;
  final String suffix = hour < 12
      ? (isTurkish ? 'ÖÖ' : 'AM')
      : (isTurkish ? 'ÖS' : 'PM');
  return '$hour12:$mm $suffix';
}

String formatClock(DateTime date, {required bool use24Hour, required bool isTurkish}) =>
    formatMinuteOfDay(date.hour * 60 + date.minute,
        use24Hour: use24Hour, isTurkish: isTurkish);

int minuteOfDayOf(DateTime date) => date.hour * 60 + date.minute;

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

DateTime dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

String greetingKey(DateTime now) {
  if (now.hour < 12) return 'greetingMorning';
  if (now.hour < 18) return 'greetingAfternoon';
  return 'greetingEvening';
}
