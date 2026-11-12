import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'data/repositories.dart';
import 'notifications/notification_service.dart';
import 'state/medication_controller.dart';
import 'state/settings_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final SharedPreferences prefs = await SharedPreferences.getInstance();

  final SettingsController settings =
      SettingsController(SettingsRepository(prefs))..load();

  final NotificationService notifications = NotificationService();
  await notifications.init();

  final MedicationController medications = MedicationController(
    repository: MedicationRepository(prefs),
    doseLogRepository: DoseLogRepository(prefs),
    notifications: notifications,
  );

  // Reminders are stored with localised text, so refresh them when the
  // language changes.
  settings.onLocaleChanged = medications.rescheduleAll;

  await medications.load();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<SettingsController>.value(value: settings),
        ChangeNotifierProvider<MedicationController>.value(value: medications),
        Provider<NotificationService>.value(value: notifications),
      ],
      child: const IlacApp(),
    ),
  );
}
