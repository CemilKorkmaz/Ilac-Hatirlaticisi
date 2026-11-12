import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'dose_log.dart';
import 'medication.dart';

/// Persists medications as a JSON string in shared preferences.
class MedicationRepository {
  MedicationRepository(this._prefs);

  final SharedPreferences _prefs;

  static const String _medicationsKey = 'medications_v1';
  static const String _nextIdKey = 'next_medication_id';

  List<Medication> load() {
    final String? raw = _prefs.getString(_medicationsKey);
    if (raw == null || raw.isEmpty) return <Medication>[];
    try {
      final dynamic decoded = jsonDecode(raw);
      if (decoded is! List) return <Medication>[];
      return decoded
          .whereType<Map<dynamic, dynamic>>()
          .map((Map<dynamic, dynamic> e) =>
              Medication.fromJson(Map<String, dynamic>.from(e)))
          .where((Medication m) => m.name.isNotEmpty && m.minutes.isNotEmpty)
          .toList();
    } catch (_) {
      return <Medication>[];
    }
  }

  Future<void> save(List<Medication> medications) {
    final List<Map<String, dynamic>> payload =
        medications.map((Medication m) => m.toJson()).toList();
    return _prefs.setString(_medicationsKey, jsonEncode(payload));
  }

  /// Hands out the next free id (persisted, so ids never clash).
  int takeNextId() {
    final int current = _prefs.getInt(_nextIdKey) ?? 1;
    _prefs.setInt(_nextIdKey, current + 1);
    return current;
  }
}

class DoseLogRepository {
  DoseLogRepository(this._prefs);

  final SharedPreferences _prefs;

  static const String _key = 'dose_log_v1';

  DoseLog load() {
    final String? raw = _prefs.getString(_key);
    if (raw == null || raw.isEmpty) return DoseLog.empty();
    try {
      final dynamic decoded = jsonDecode(raw);
      if (decoded is! Map) return DoseLog.empty();
      return DoseLog.fromJson(Map<String, dynamic>.from(decoded));
    } catch (_) {
      return DoseLog.empty();
    }
  }

  Future<void> save(DoseLog log) =>
      _prefs.setString(_key, jsonEncode(log.toJson()));
}

/// Tiny typed wrapper around shared preferences for the settings screen.
class SettingsRepository {
  SettingsRepository(this._prefs);

  final SharedPreferences _prefs;

  String? getString(String key) => _prefs.getString(key);
  bool? getBool(String key) => _prefs.getBool(key);

  Future<void> setString(String key, String? value) async {
    if (value == null) {
      await _prefs.remove(key);
    } else {
      await _prefs.setString(key, value);
    }
  }

  Future<void> setBool(String key, bool value) => _prefs.setBool(key, value);

  Future<void> remove(String key) => _prefs.remove(key);
}
