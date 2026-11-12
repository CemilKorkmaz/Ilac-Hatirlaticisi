/// The kind of medication — only used for the icon/colour of the card.
enum MedicationKind { pill, syrup, drops, injection, vitamin, other }

/// A medication (or vitamin) the user wants to be reminded about.
class Medication {
  Medication({
    required this.id,
    required this.name,
    required this.kind,
    required this.minutes,
    this.weekdays = const <int>{},
    this.dosage,
    this.notes,
    this.enabled = true,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  /// Stable, app-wide unique id (also used to derive notification ids).
  final int id;
  final String name;
  final MedicationKind kind;

  /// Reminder times expressed as minutes since midnight, ascending.
  final List<int> minutes;

  /// 1 = Monday … 7 = Sunday. Empty means "every day".
  final Set<int> weekdays;

  final String? dosage;
  final String? notes;
  final bool enabled;
  final DateTime createdAt;

  bool get isDaily => weekdays.isEmpty || weekdays.length >= 7;

  bool isActiveOn(DateTime date) =>
      enabled && (isDaily || weekdays.contains(date.weekday));

  /// Deterministic notification id: one slot per (time, weekday) pair.
  /// `weekday` is 0 for daily reminders.
  int notificationId(int timeIndex, int weekday) =>
      id * 100 + timeIndex * 8 + weekday;

  Medication copyWith({
    String? name,
    MedicationKind? kind,
    List<int>? minutes,
    Set<int>? weekdays,
    Object? dosage = _sentinel,
    Object? notes = _sentinel,
    bool? enabled,
  }) {
    return Medication(
      id: id,
      name: name ?? this.name,
      kind: kind ?? this.kind,
      minutes: minutes ?? this.minutes,
      weekdays: weekdays ?? this.weekdays,
      dosage: dosage == _sentinel ? this.dosage : dosage as String?,
      notes: notes == _sentinel ? this.notes : notes as String?,
      enabled: enabled ?? this.enabled,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'kind': kind.name,
        'minutes': minutes,
        'weekdays': weekdays.toList()..sort(),
        'dosage': dosage,
        'notes': notes,
        'enabled': enabled,
        'createdAt': createdAt.toIso8601String(),
      };

  factory Medication.fromJson(Map<String, dynamic> json) {
    final List<int> minutes = ((json['minutes'] as List<dynamic>?) ??
            const <dynamic>[])
        .map((dynamic e) => (e as num).toInt())
        .toList()
      ..sort();
    final Set<int> weekdays = ((json['weekdays'] as List<dynamic>?) ??
            const <dynamic>[])
        .map((dynamic e) => (e as num).toInt())
        .toSet();
    return Medication(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String?) ?? '',
      kind: MedicationKind.values.firstWhere(
        (MedicationKind k) => k.name == json['kind'],
        orElse: () => MedicationKind.pill,
      ),
      minutes: minutes,
      weekdays: weekdays,
      dosage: json['dosage'] as String?,
      notes: json['notes'] as String?,
      enabled: (json['enabled'] as bool?) ?? true,
      createdAt: DateTime.tryParse((json['createdAt'] as String?) ?? '') ??
          DateTime.now(),
    );
  }
}

const Object _sentinel = Object();
