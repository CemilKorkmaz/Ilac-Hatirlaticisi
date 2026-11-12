// Renders the real app screens to PNG files for the Play Store listing.
//
//   flutter test tool/screenshots/store_screenshots_test.dart
//
// This file lives outside test/ on purpose: it is not part of the normal test
// suite. It wires the app up like lib/main.dart and lib/app.dart do (same
// screens, same controllers, same theme), fills it with sample data and saves
// what is on screen to store/play/screenshots/raw/. The "Store screenshots"
// GitHub workflow runs it.
//
// The only difference from the real app is the font: the app uses the system
// font, which does not exist in the test environment, so the theme here names
// Roboto (the Android system font) and an emoji font explicitly.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ilac_hatirlaticisi/core/app_theme.dart';
import 'package:ilac_hatirlaticisi/data/dose_log.dart';
import 'package:ilac_hatirlaticisi/data/medication.dart';
import 'package:ilac_hatirlaticisi/data/repositories.dart';
import 'package:ilac_hatirlaticisi/l10n/app_strings.dart';
import 'package:ilac_hatirlaticisi/notifications/notification_service.dart';
import 'package:ilac_hatirlaticisi/screens/home_shell.dart';
import 'package:ilac_hatirlaticisi/state/medication_controller.dart';
import 'package:ilac_hatirlaticisi/state/settings_controller.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Logical screen size and pixel ratio of the simulated phone
/// (380 × 740 dp at 2x → 760 × 1480 px files).
const Size _logicalSize = Size(380, 740);
const double _pixelRatio = 2;
const double _statusBarHeight = 28;
const double _gestureBarHeight = 16;

const String _outDir = 'store/play/screenshots/raw';

const String _textFont = 'Roboto';
const String _emojiFont = 'ScreenshotEmoji';

final GlobalKey _shotKey = GlobalKey();

typedef _Steps = Future<void> Function(WidgetTester tester);

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFonts();
  });

  for (final String lang in <String>['tr', 'en']) {
    _shot(lang, 'today', dark: false, steps: (WidgetTester tester) async {});
    _shot(lang, 'meds', dark: false, steps: (WidgetTester tester) async {
      await tester.tap(find.byIcon(CupertinoIcons.list_bullet).first);
    });
    _shot(lang, 'form', dark: false, steps: (WidgetTester tester) async {
      await tester.tap(find.byIcon(CupertinoIcons.list_bullet).first);
      await _settle(tester);
      await tester.tap(find.text('Omega 3').first);
    });
    _shot(lang, 'today_dark', dark: true, steps: (WidgetTester tester) async {});
    _shot(lang, 'settings', dark: false, steps: (WidgetTester tester) async {
      await tester.tap(find.byIcon(CupertinoIcons.settings).first);
    });
  }
}

void _shot(
  String lang,
  String name, {
  required bool dark,
  required _Steps steps,
}) {
  testWidgets('$lang $name', (WidgetTester tester) async {
    tester.view.physicalSize = _logicalSize * _pixelRatio;
    tester.view.devicePixelRatio = _pixelRatio;
    const FakeViewPadding insets = FakeViewPadding(
      top: _statusBarHeight * _pixelRatio,
      bottom: _gestureBarHeight * _pixelRatio,
    );
    tester.view.padding = insets;
    tester.view.viewPadding = insets;
    addTearDown(tester.view.reset);

    // Tests draw shadows as solid blocks unless this is switched off.
    debugDisableShadows = false;
    try {
      final _SampleApp app = await _buildApp(lang: lang, dark: dark);
      await tester.pumpWidget(_PhoneChrome(dark: dark, child: app.widget));
      await _settle(tester);
      await steps(tester);
      await _settle(tester);
      await _save(tester, '${lang}_$name');

      // Unmount so timers (today screen refresh) are cancelled.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 3));
      app.settings.dispose();
    } finally {
      debugDisableShadows = true;
    }
  });
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 700));
  await tester.pump(const Duration(milliseconds: 700));
}

Future<void> _save(WidgetTester tester, String name) async {
  final RenderRepaintBoundary boundary =
      tester.renderObject<RenderRepaintBoundary>(find.byKey(_shotKey));
  await tester.runAsync<void>(() async {
    final ui.Image image = await boundary.toImage(pixelRatio: _pixelRatio);
    final ByteData? bytes =
        await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    final File file = File('$_outDir/$name.png');
    file.parent.createSync(recursive: true);
    file.writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

class _SampleApp {
  const _SampleApp(this.widget, this.settings);

  final Widget widget;
  final SettingsController settings;
}

/// Same wiring as lib/main.dart, with sample data instead of the device
/// storage and without touching the notification plugin.
Future<_SampleApp> _buildApp({required String lang, required bool dark}) async {
  final bool tr = lang == 'tr';
  final DateTime now = DateTime.now();

  // A "specific days" medicine that is never due today, so the Today screen
  // shows the same doses whatever day the screenshots are rendered on.
  final Set<int> otherDays = <int>{1, 3, 5}.contains(now.weekday)
      ? <int>{2, 4, 6}
      : <int>{1, 3, 5};

  final List<Medication> medications = <Medication>[
    Medication(
      id: 1,
      name: 'Vitamin D3',
      kind: MedicationKind.vitamin,
      minutes: const <int>[8 * 60],
      dosage: tr ? '1 damla' : '1 drop',
    ),
    Medication(
      id: 2,
      name: tr ? 'Tansiyon ilacı' : 'Blood pressure pill',
      kind: MedicationKind.pill,
      minutes: const <int>[9 * 60],
      dosage: '1 tablet',
      notes: tr ? 'Tok karnına' : 'After a meal',
    ),
    Medication(
      id: 3,
      name: 'Omega 3',
      kind: MedicationKind.pill,
      minutes: const <int>[13 * 60, 20 * 60],
      dosage: tr ? '1 kapsül' : '1 capsule',
    ),
    Medication(
      id: 4,
      name: tr ? 'Magnezyum' : 'Magnesium',
      kind: MedicationKind.vitamin,
      minutes: const <int>[21 * 60 + 30],
      dosage: '1 tablet',
    ),
    Medication(
      id: 5,
      name: tr ? 'B12 iğnesi' : 'B12 injection',
      kind: MedicationKind.injection,
      minutes: const <int>[10 * 60],
      weekdays: otherDays,
      dosage: tr ? '1 ampul' : '1 ampoule',
    ),
  ];

  final DoseLog log = DoseLog.empty()
    ..set(1, now, 8 * 60, DoseStatus.taken)
    ..set(2, now, 9 * 60, DoseStatus.taken);

  SharedPreferences.setMockInitialValues(<String, Object>{
    'settings_locale': lang,
    'settings_theme': dark ? 'dark' : 'light',
    'settings_24h': true,
    'settings_notifications_requested': true,
    'settings_notifications_granted': true,
    'settings_onboarding_done': true,
    'medications_v1': jsonEncode(
      medications.map((Medication m) => m.toJson()).toList(),
    ),
    'dose_log_v1': jsonEncode(log.toJson()),
    'next_medication_id': 10,
  });
  final SharedPreferences prefs = await SharedPreferences.getInstance();

  final SettingsController settings =
      SettingsController(SettingsRepository(prefs))..load();
  // Not initialised on purpose: the controller then skips scheduling.
  final NotificationService notifications = NotificationService();
  final MedicationController controller = MedicationController(
    repository: MedicationRepository(prefs),
    doseLogRepository: DoseLogRepository(prefs),
    notifications: notifications,
  );
  await controller.load();

  final Widget widget = MultiProvider(
    providers: [
      ChangeNotifierProvider<SettingsController>.value(value: settings),
      ChangeNotifierProvider<MedicationController>.value(value: controller),
      Provider<NotificationService>.value(value: notifications),
    ],
    child: const _ScreenshotApp(),
  );
  return _SampleApp(widget, settings);
}

/// Mirrors `IlacApp` (lib/app.dart); only the font families are added.
class _ScreenshotApp extends StatelessWidget {
  const _ScreenshotApp();

  @override
  Widget build(BuildContext context) {
    final SettingsController settings = context.watch<SettingsController>();
    final Locale locale = settings.effectiveLocale;
    Strings.use(locale);

    return CupertinoApp(
      debugShowCheckedModeBanner: false,
      theme: _withFonts(AppTheme.build(settings.brightness)),
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        AppLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      home: const HomeShell(),
    );
  }
}

CupertinoThemeData _withFonts(CupertinoThemeData theme) {
  TextStyle font(TextStyle style) => style.copyWith(
        fontFamily: _textFont,
        fontFamilyFallback: const <String>[_emojiFont],
      );
  final CupertinoTextThemeData text = theme.textTheme;
  return theme.copyWith(
    textTheme: CupertinoTextThemeData(
      textStyle: font(text.textStyle),
      actionTextStyle: font(text.actionTextStyle),
      tabLabelTextStyle: font(text.tabLabelTextStyle),
      navTitleTextStyle: font(text.navTitleTextStyle),
      navLargeTitleTextStyle: font(text.navLargeTitleTextStyle),
      navActionTextStyle: font(text.navActionTextStyle),
      pickerTextStyle: font(text.pickerTextStyle),
      dateTimePickerTextStyle: font(text.dateTimePickerTextStyle),
    ),
  );
}

/// The app plus a drawn status bar and gesture bar, as on a real phone.
class _PhoneChrome extends StatelessWidget {
  const _PhoneChrome({required this.dark, required this.child});

  final bool dark;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final Color foreground =
        dark ? const Color(0xFFFFFFFF) : const Color(0xFF1C1C1E);
    final Color gestureBar =
        dark ? const Color(0x99FFFFFF) : const Color(0x991C1C1E);
    final DateTime now = DateTime.now();
    final String clock = '${now.hour.toString().padLeft(2, '0')}:'
        '${now.minute.toString().padLeft(2, '0')}';

    return RepaintBoundary(
      key: _shotKey,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Stack(
          children: <Widget>[
            Positioned.fill(child: child),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: _statusBarHeight,
              child: IgnorePointer(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: <Widget>[
                      Text(
                        clock,
                        style: TextStyle(
                          fontFamily: _textFont,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: foreground,
                          decoration: TextDecoration.none,
                        ),
                      ),
                      const Spacer(),
                      Icon(Icons.signal_wifi_4_bar,
                          size: 15, color: foreground),
                      const SizedBox(width: 5),
                      Icon(Icons.signal_cellular_4_bar,
                          size: 15, color: foreground),
                      const SizedBox(width: 5),
                      Icon(Icons.battery_full, size: 15, color: foreground),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 6,
              child: IgnorePointer(
                child: Center(
                  child: Container(
                    width: 108,
                    height: 4,
                    decoration: BoxDecoration(
                      color: gestureBar,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tests render text as boxes unless real fonts are registered: icon fonts
/// come from the asset bundle, Roboto from the Flutter SDK cache and the emoji
/// font (used for the medicine type badges) from the system.
Future<void> _loadFonts() async {
  final List<dynamic> manifest =
      json.decode(await rootBundle.loadString('FontManifest.json'))
          as List<dynamic>;
  for (final dynamic entry in manifest) {
    final Map<String, dynamic> family = entry as Map<String, dynamic>;
    final FontLoader loader = FontLoader(family['family'] as String);
    for (final dynamic font in family['fonts'] as List<dynamic>) {
      final String asset = (font as Map<String, dynamic>)['asset'] as String;
      loader.addFont(rootBundle.load(asset));
    }
    await loader.load();
  }

  final Directory fontDir = _robotoDirectory();
  await _register(_textFont, <File>[
    for (final String name in const <String>[
      'Roboto-Light.ttf',
      'Roboto-Regular.ttf',
      'Roboto-Medium.ttf',
      'Roboto-Bold.ttf',
    ])
      File('${fontDir.path}/$name'),
  ]);

  final File emoji = File(
    Platform.environment['SCREENSHOT_EMOJI_FONT'] ??
        '/usr/share/fonts/truetype/noto/NotoColorEmoji.ttf',
  );
  if (!emoji.existsSync()) {
    throw StateError('Emoji font not found: ${emoji.path}');
  }
  await _register(_emojiFont, <File>[emoji]);
}

Future<void> _register(String family, List<File> files) async {
  final FontLoader loader = FontLoader(family);
  for (final File file in files) {
    loader.addFont(
      Future<ByteData>.value(ByteData.sublistView(file.readAsBytesSync())),
    );
  }
  await loader.load();
}

Directory _robotoDirectory() {
  final Map<String, String> env = Platform.environment;
  final List<String> candidates = <String>[
    if (env['SCREENSHOT_FONT_DIR'] != null) env['SCREENSHOT_FONT_DIR']!,
    if (env['FLUTTER_ROOT'] != null)
      '${env['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts',
    // …/bin/cache/artifacts/engine/<platform>/flutter_tester
    '${File(Platform.resolvedExecutable).parent.parent.parent.path}/material_fonts',
  ];
  for (final String path in candidates) {
    if (File('$path/Roboto-Regular.ttf').existsSync()) return Directory(path);
  }
  throw StateError('Roboto fonts not found. Looked in: $candidates');
}
