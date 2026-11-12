import 'package:flutter_test/flutter_test.dart';
import 'package:ilac_hatirlaticisi/core/formatters.dart';
import 'package:ilac_hatirlaticisi/core/schedule_math.dart';

void main() {
  test('24 hour formatting', () {
    expect(formatMinuteOfDay(0, use24Hour: true, isTurkish: true), '00:00');
    expect(formatMinuteOfDay(8 * 60 + 5, use24Hour: true, isTurkish: true), '08:05');
    expect(formatMinuteOfDay(23 * 60 + 59, use24Hour: true, isTurkish: false), '23:59');
  });

  test('12 hour formatting', () {
    expect(formatMinuteOfDay(8 * 60 + 5, use24Hour: false, isTurkish: false), '8:05 AM');
    expect(formatMinuteOfDay(13 * 60 + 30, use24Hour: false, isTurkish: false), '1:30 PM');
    expect(formatMinuteOfDay(0, use24Hour: false, isTurkish: true), '12:00 ÖÖ');
    expect(formatMinuteOfDay(12 * 60, use24Hour: false, isTurkish: true), '12:00 ÖS');
  });

  test('greeting depends on the hour', () {
    expect(greetingKey(DateTime(2026, 11, 12, 7)), 'greetingMorning');
    expect(greetingKey(DateTime(2026, 11, 12, 14)), 'greetingAfternoon');
    expect(greetingKey(DateTime(2026, 11, 12, 21)), 'greetingEvening');
  });

  test('same day helper', () {
    expect(isSameDay(DateTime(2026, 11, 12, 8), DateTime(2026, 11, 12, 23)), isTrue);
    expect(isSameDay(DateTime(2026, 11, 12), DateTime(2026, 11, 13)), isFalse);
  });

  test('minuteOfDayOf', () {
    expect(minuteOfDayOf(DateTime(2026, 11, 12, 9, 30)), 570);
    expect(untilNext(DateTime(2026, 11, 12, 9), DateTime(2026, 11, 12, 10)),
        const Duration(hours: 1));
  });
}
