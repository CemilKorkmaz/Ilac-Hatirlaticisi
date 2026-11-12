import 'package:flutter_test/flutter_test.dart';
import 'package:ilac_hatirlaticisi/core/schedule_math.dart';

void main() {
  group('nextOccurrence', () {
    final DateTime now = DateTime(2026, 11, 12, 10, 0); // Thursday 10:00

    test('returns tomorrow when the time already passed today', () {
      expect(
        nextOccurrence(now: now, minuteOfDay: 8 * 60),
        DateTime(2026, 11, 13, 8, 0),
      );
    });

    test('returns today when the time is still ahead', () {
      expect(
        nextOccurrence(now: now, minuteOfDay: 20 * 60),
        DateTime(2026, 11, 12, 20, 0),
      );
    });

    test('skips the current minute (must be strictly after now)', () {
      expect(
        nextOccurrence(now: now, minuteOfDay: 10 * 60),
        DateTime(2026, 11, 13, 10, 0),
      );
    });

    test('honours the weekday filter', () {
      expect(
        nextOccurrence(now: now, minuteOfDay: 9 * 60, weekday: DateTime.monday),
        DateTime(2026, 11, 16, 9, 0),
      );
    });

    test('picks the same day when the weekday matches and time is ahead', () {
      expect(
        nextOccurrence(now: now, minuteOfDay: 12 * 60, weekday: DateTime.thursday),
        DateTime(2026, 11, 12, 12, 0),
      );
    });
  });

  group('minutesForDay', () {
    const List<int> minutes = <int>[1200, 480];

    test('every day when the weekday set is empty', () {
      expect(
        minutesForDay(weekdayOfDate: DateTime.wednesday, minutes: minutes, weekdays: <int>{}),
        <int>[480, 1200],
      );
    });

    test('only the selected weekdays', () {
      expect(
        minutesForDay(
          weekdayOfDate: DateTime.wednesday,
          minutes: minutes,
          weekdays: <int>{DateTime.monday, DateTime.wednesday},
        ),
        <int>[480, 1200],
      );
      expect(
        minutesForDay(
          weekdayOfDate: DateTime.friday,
          minutes: minutes,
          weekdays: <int>{DateTime.monday},
        ),
        isEmpty,
      );
    });
  });

  test('untilNext never returns a negative duration', () {
    final DateTime next = DateTime(2026, 11, 12, 8, 0);
    expect(untilNext(DateTime(2026, 11, 12, 10, 0), next), Duration.zero);
    expect(
      untilNext(DateTime(2026, 11, 12, 7, 0), next),
      const Duration(hours: 1),
    );
  });
}
