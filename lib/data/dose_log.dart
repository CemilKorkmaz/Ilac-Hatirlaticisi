/// Whether a single scheduled dose was taken or skipped.
enum DoseStatus { taken, skipped }

/// Very small key/value store for "did I take my pill today" answers.
///
/// Key format: `medicationId|yyyy-MM-dd|minuteOfDay`.
class DoseLog {
  DoseLog._(this._entries);

  factory DoseLog.empty() => DoseLog._(<String, DoseStatus>{});

  factory DoseLog.fromJson(Map<String, dynamic> json) {
    final Map<String, DoseStatus> entries = <String, DoseStatus>{};
    json.forEach((String key, dynamic value) {
      for (final DoseStatus status in DoseStatus.values) {
        if (status.name == value) {
          entries[key] = status;
          break;
        }
      }
    });
    return DoseLog._(entries);
  }

  final Map<String, DoseStatus> _entries;

  static String dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  static String keyOf(int medicationId, DateTime date, int minute) =>
      '$medicationId|${dateKey(date)}|$minute';

  DoseStatus? statusOf(int medicationId, DateTime date, int minute) =>
      _entries[keyOf(medicationId, date, minute)];

  void set(int medicationId, DateTime date, int minute, DoseStatus? status) {
    final String key = keyOf(medicationId, date, minute);
    if (status == null) {
      _entries.remove(key);
    } else {
      _entries[key] = status;
    }
  }

  void removeForMedication(int medicationId) {
    _entries.removeWhere(
      (String key, DoseStatus value) => key.startsWith('$medicationId|'),
    );
  }

  void clear() => _entries.clear();

  Map<String, dynamic> toJson() => _entries.map(
        (String key, DoseStatus value) =>
            MapEntry<String, dynamic>(key, value.name),
      );

  /// How many doses were marked as taken on [date].
  int takenCountOn(DateTime date) {
    final String day = dateKey(date);
    return _entries.entries.where((MapEntry<String, DoseStatus> entry) {
      if (entry.value != DoseStatus.taken) return false;
      final List<String> parts = entry.key.split('|');
      return parts.length == 3 && parts[1] == day;
    }).length;
  }

  /// Drops entries older than [keepDays] so preferences stay small.
  void prune({int keepDays = 90}) {
    final DateTime now = DateTime.now();
    final DateTime cutoff =
        DateTime(now.year, now.month, now.day).subtract(Duration(days: keepDays));
    _entries.removeWhere((String key, DoseStatus value) {
      final List<String> parts = key.split('|');
      if (parts.length != 3) return true;
      final DateTime? date = DateTime.tryParse(parts[1]);
      return date == null || date.isBefore(cutoff);
    });
  }
}
