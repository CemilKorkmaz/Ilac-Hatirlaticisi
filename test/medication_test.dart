import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:ilac_hatirlaticisi/data/dose_log.dart';
import 'package:ilac_hatirlaticisi/data/medication.dart';

void main() {
  Medication buildMedication() => Medication(
        id: 7,
        name: 'Vitamin D3',
        kind: MedicationKind.vitamin,
        minutes: <int>[480, 1200],
        weekdays: <int>{DateTime.monday, DateTime.wednesday, DateTime.friday},
        dosage: '1 damla',
        notes: 'tok karnına',
      );

  test('survives a JSON round trip', () {
    final Medication medication = buildMedication();
    final Map<String, dynamic> json = jsonDecode(jsonEncode(medication.toJson()))
        as Map<String, dynamic>;
    final Medication restored = Medication.fromJson(json);

    expect(restored.id, medication.id);
    expect(restored.name, medication.name);
    expect(restored.kind, MedicationKind.vitamin);
    expect(restored.minutes, <int>[480, 1200]);
    expect(restored.weekdays, medication.weekdays);
    expect(restored.dosage, '1 damla');
    expect(restored.notes, 'tok karnına');
    expect(restored.enabled, isTrue);
  });

  test('empty weekday set means every day', () {
    final Medication medication = Medication(
      id: 1,
      name: 'A',
      kind: MedicationKind.pill,
      minutes: <int>[600],
    );
    expect(medication.isDaily, isTrue);
    expect(medication.isActiveOn(DateTime(2026, 11, 12)), isTrue);
  });

  test('only active on the chosen weekdays when disabled it is never active',
      () {
    final Medication medication = buildMedication();
    expect(medication.isActiveOn(DateTime(2026, 11, 9)), isTrue); // Monday
    expect(medication.isActiveOn(DateTime(2026, 11, 10)), isFalse); // Tuesday
    expect(medication.copyWith(enabled: false).isActiveOn(DateTime(2026, 11, 9)),
        isFalse);
  });

  test('notification ids never collide inside one medication', () {
    final Medication medication = buildMedication();
    final Set<int> ids = <int>{};
    for (int timeIndex = 0; timeIndex < medication.minutes.length; timeIndex++) {
      for (int weekday = 0; weekday <= 7; weekday++) {
        ids.add(medication.notificationId(timeIndex, weekday));
      }
    }
    expect(ids.length, medication.minutes.length * 8);
  });

  group('DoseLog', () {
    test('stores and clears a dose status', () {
      final DoseLog log = DoseLog.empty();
      final DateTime day = DateTime(2026, 11, 12);

      expect(log.statusOf(1, day, 480), isNull);
      log.set(1, day, 480, DoseStatus.taken);
      expect(log.statusOf(1, day, 480), DoseStatus.taken);
      expect(log.takenCountOn(day), 1);

      log.set(1, day, 480, null);
      expect(log.statusOf(1, day, 480), isNull);
    });

    test('round trips through JSON and forgets per-medication entries', () {
      final DoseLog log = DoseLog.empty();
      final DateTime day = DateTime(2026, 11, 12);
      log.set(1, day, 480, DoseStatus.taken);
      log.set(2, day, 480, DoseStatus.skipped);

      final DoseLog restored = DoseLog.fromJson(
        jsonDecode(jsonEncode(log.toJson())) as Map<String, dynamic>,
      );
      expect(restored.statusOf(1, day, 480), DoseStatus.taken);
      expect(restored.statusOf(2, day, 480), DoseStatus.skipped);

      restored.removeForMedication(1);
      expect(restored.statusOf(1, day, 480), isNull);
      expect(restored.statusOf(2, day, 480), DoseStatus.skipped);
    });
  });
}
