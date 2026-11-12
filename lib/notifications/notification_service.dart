import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../core/schedule_math.dart';
import '../data/medication.dart';

/// Text of a single reminder (already localised by the caller).
class ReminderText {
  const ReminderText(this.title, this.body);

  final String title;
  final String body;
}

/// Wraps `flutter_local_notifications`:
/// * initialises the plugin + the device time zone,
/// * asks for permissions,
/// * (re)schedules one repeating notification per time and weekday.
class NotificationService {
  NotificationService();

  static const String channelId = 'med_reminders';
  static const String channelName = 'İlaç ve Vitamin Hatırlatmaları';

  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    channelId,
    channelName,
    description: 'Zamanı gelen ilaç ve vitamin dozları için hatırlatmalar',
    importance: Importance.max,
    playSound: true,
    enableVibration: true,
  );

  static const NotificationDetails _details = NotificationDetails(
    android: AndroidNotificationDetails(
      channelId,
      channelName,
      channelDescription:
          'Zamanı gelen ilaç ve vitamin dozları için hatırlatmalar',
      importance: Importance.max,
      priority: Priority.high,
      category: AndroidNotificationCategory.reminder,
      playSound: true,
      enableVibration: true,
      enableLights: true,
      ticker: 'İlaç hatırlatması',
    ),
    iOS: DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    ),
  );

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  bool _supported = true;

  bool get initialized => _initialized;
  bool get isSupported => _supported;

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  IOSFlutterLocalNotificationsPlugin? get _ios => _plugin
      .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();

  Future<void> init({ValueChanged<String?>? onNotificationTap}) async {
    if (kIsWeb) {
      _supported = false;
      return;
    }
    try {
      tz_data.initializeTimeZones();
      try {
        final TimezoneInfo info = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(info.identifier));
      } catch (error) {
        // Falls back to UTC; reminders still fire, only time-zone edge cases
        // (DST) would be off.
        debugPrint('NotificationService: time zone lookup failed ($error)');
      }

      const AndroidInitializationSettings androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      const DarwinInitializationSettings darwinSettings =
          DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );

      const InitializationSettings settings = InitializationSettings(
        android: androidSettings,
        iOS: darwinSettings,
        macOS: darwinSettings,
      );

      await _plugin.initialize(
        settings,
        onDidReceiveNotificationResponse: (NotificationResponse response) {
          onNotificationTap?.call(response.payload);
        },
      );

      await _android?.createNotificationChannel(_channel);
      _initialized = true;
    } catch (error, stackTrace) {
      _supported = false;
      debugPrint('NotificationService.init failed: $error\n$stackTrace');
    }
  }

  /// Shows the Android 13+ / iOS permission prompt.
  Future<bool> requestPermissions() async {
    if (!_supported) return false;
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final bool? granted = await _android?.requestNotificationsPermission();
        return granted ?? false;
      }
      if (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS) {
        final bool? granted = await _ios?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        return granted ?? false;
      }
    } catch (error) {
      debugPrint('NotificationService.requestPermissions failed: $error');
    }
    return false;
  }

  /// Android 12+ lets the user allow exact alarms; without it the OS may
  /// deliver reminders a few minutes late.
  Future<bool> requestExactAlarms() async {
    try {
      final bool? granted = await _android?.requestExactAlarmsPermission();
      return granted ?? false;
    } catch (error) {
      debugPrint('NotificationService.requestExactAlarms failed: $error');
      return false;
    }
  }

  Future<void> cancelAll() async {
    if (!_initialized) return;
    try {
      await _plugin.cancelAll();
    } catch (error) {
      debugPrint('NotificationService.cancelAll failed: $error');
    }
  }

  /// Cancels everything and schedules the current state of [medications].
  Future<void> rescheduleAll(
    List<Medication> medications,
    ReminderText Function(Medication) textFor,
  ) async {
    if (!_initialized) return;
    await cancelAll();
    final DateTime now = DateTime.now();
    for (final Medication medication in medications) {
      if (!medication.enabled) continue;
      await _scheduleMedication(medication, textFor(medication), now);
    }
  }

  Future<void> _scheduleMedication(
    Medication medication,
    ReminderText text,
    DateTime now,
  ) async {
    for (int i = 0; i < medication.minutes.length; i++) {
      final int minute = medication.minutes[i];
      if (_isBlank(text)) continue;

      if (medication.isDaily) {
        final DateTime? next = nextOccurrence(now: now, minuteOfDay: minute);
        if (next == null) continue;
        await _zonedSchedule(
          id: medication.notificationId(i, 0),
          text: text,
          when: next,
          repeat: DateTimeComponents.time,
        );
      } else {
        for (final int weekday in medication.weekdays) {
          final DateTime? next = nextOccurrence(
            now: now,
            minuteOfDay: minute,
            weekday: weekday,
          );
          if (next == null) continue;
          await _zonedSchedule(
            id: medication.notificationId(i, weekday),
            text: text,
            when: next,
            repeat: DateTimeComponents.dayOfWeekAndTime,
          );
        }
      }
    }
  }

  bool _isBlank(ReminderText text) => text.title.trim().isEmpty;

  Future<void> _zonedSchedule({
    required int id,
    required ReminderText text,
    required DateTime when,
    required DateTimeComponents repeat,
  }) async {
    final tz.TZDateTime scheduled = tz.TZDateTime.from(when, tz.local);
    try {
      await _plugin.zonedSchedule(
        id,
        text.title,
        text.body,
        scheduled,
        _details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents: repeat,
        payload: 'reminder',
      );
    } on PlatformException catch (error) {
      // Exact alarms are not allowed (Android 14+ default) — retry inexactly
      // so the reminder still arrives, just possibly a few minutes later.
      debugPrint('Exact alarm failed ($error), retrying inexact.');
      try {
        await _plugin.zonedSchedule(
          id,
          text.title,
          text.body,
          scheduled,
          _details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: repeat,
          payload: 'reminder',
        );
      } catch (retryError) {
        debugPrint('NotificationService.zonedSchedule failed: $retryError');
      }
    } catch (error) {
      debugPrint('NotificationService.zonedSchedule failed: $error');
    }
  }

  /// Immediately shows a notification (used by the settings "test" button).
  Future<bool> showTest(ReminderText text) async {
    if (!_initialized) return false;
    try {
      await _plugin.show(999999, text.title, text.body, _details);
      return true;
    } catch (error) {
      debugPrint('NotificationService.showTest failed: $error');
      return false;
    }
  }
}
