import 'package:flutter/foundation.dart';

import '../data/dose_log.dart';
import '../data/medication.dart';
import '../data/repositories.dart';
import '../l10n/app_strings.dart';
import '../notifications/notification_service.dart';

/// One scheduled dose on a specific day, with its current status.
class TodayDose {
  const TodayDose({
    required this.medication,
    required this.date,
    required this.minute,
    this.status,
  });

  final Medication medication;
  final DateTime date;

  /// Minutes since midnight.
  final int minute;
  final DoseStatus? status;

  DateTime get time =>
      DateTime(date.year, date.month, date.day, minute ~/ 60, minute % 60);

  bool get isTaken => status == DoseStatus.taken;
  bool get isSkipped => status == DoseStatus.skipped;
  bool get isPending => status == null;

  String get key => '${medication.id}-${date.month}-${date.day}-$minute';
}

class MedicationController extends ChangeNotifier {
  MedicationController({
    required MedicationRepository repository,
    required DoseLogRepository doseLogRepository,
    required NotificationService notifications,
  })  : _repository = repository,
        _doseLogRepository = doseLogRepository,
        _notifications = notifications;

  final MedicationRepository _repository;
  final DoseLogRepository _doseLogRepository;
  final NotificationService _notifications;

  List<Medication> _medications = <Medication>[];
  DoseLog _log = DoseLog.empty();
  bool _loaded = false;

  List<Medication> get medications => List<Medication>.unmodifiable(_medications);
  bool get isLoaded => _loaded;
  bool get hasMedications => _medications.isNotEmpty;
  int get activeCount => _medications.where((Medication m) => m.enabled).length;

  Future<void> load() async {
    _medications = _repository.load();
    _sortMedications();
    _log = _doseLogRepository.load()..prune();
    _loaded = true;
    notifyListeners();
    await rescheduleAll();
  }

  void _sortMedications() {
    _medications.sort((Medication a, Medication b) {
      final int firstA = a.minutes.isEmpty ? 0 : a.minutes.first;
      final int firstB = b.minutes.isEmpty ? 0 : b.minutes.first;
      if (firstA != firstB) return firstA.compareTo(firstB);
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
  }

  ReminderText _textFor(Medication medication) {
    final AppLocalizations l10n = Strings.current;
    return ReminderText(
      l10n.notificationTitle(),
      l10n.notificationBody(medication.name, medication.dosage),
    );
  }

  Future<void> rescheduleAll() async {
    if (!_notifications.initialized) return;
    await _notifications.rescheduleAll(_medications, _textFor);
  }

  int nextId() => _repository.takeNextId();

  /// Re-reads nothing but re-emits state and re-arms the notifications.
  /// Called when the app comes back to the foreground.
  Future<void> refresh() async {
    notifyListeners();
    await rescheduleAll();
  }

  Future<void> save(Medication medication) async {
    final int index =
        _medications.indexWhere((Medication m) => m.id == medication.id);
    if (index == -1) {
      _medications = <Medication>[..._medications, medication];
    } else {
      final List<Medication> next = List<Medication>.of(_medications);
      next[index] = medication;
      _medications = next;
    }
    _sortMedications();
    notifyListeners();
    await _repository.save(_medications);
    await rescheduleAll();
  }

  Future<void> delete(int id) async {
    _medications =
        _medications.where((Medication m) => m.id != id).toList(growable: false);
    _log.removeForMedication(id);
    notifyListeners();
    await _repository.save(_medications);
    await _doseLogRepository.save(_log);
    await rescheduleAll();
  }

  Future<void> setEnabled(int id, bool enabled) async {
    final int index = _medications.indexWhere((Medication m) => m.id == id);
    if (index == -1) return;
    final List<Medication> next = List<Medication>.of(_medications);
    next[index] = next[index].copyWith(enabled: enabled);
    _medications = next;
    notifyListeners();
    await _repository.save(_medications);
    await rescheduleAll();
  }

  Future<void> markDose(TodayDose dose, DoseStatus? status) async {
    _log.set(dose.medication.id, dose.date, dose.minute, status);
    notifyListeners();
    await _doseLogRepository.save(_log);
  }

  List<TodayDose> dosesFor(DateTime date) {
    final List<TodayDose> doses = <TodayDose>[];
    for (final Medication medication in _medications) {
      if (!medication.isActiveOn(date)) continue;
      for (final int minute in medication.minutes) {
        doses.add(
          TodayDose(
            medication: medication,
            date: date,
            minute: minute,
            status: _log.statusOf(medication.id, date, minute),
          ),
        );
      }
    }
    doses.sort((TodayDose a, TodayDose b) {
      final int byTime = a.minute.compareTo(b.minute);
      if (byTime != 0) return byTime;
      return a.medication.name.compareTo(b.medication.name);
    });
    return doses;
  }

  TodayDose? nextDose(DateTime now) {
    for (final TodayDose dose in dosesFor(now)) {
      if (dose.isPending && dose.time.isAfter(now)) return dose;
    }
    return null;
  }

  int takenCountOn(DateTime date) =>
      dosesFor(date).where((TodayDose d) => d.isTaken).length;

  Future<void> resetAll() async {
    _medications = <Medication>[];
    _log.clear();
    notifyListeners();
    await _repository.save(_medications);
    await _doseLogRepository.save(_log);
    await _notifications.cancelAll();
  }
}
