import 'package:flutter/widgets.dart';

import '../data/repositories.dart';
import '../l10n/app_strings.dart';

/// Theme choice, independent from Material's `ThemeMode` (Cupertino app).
enum AppThemeMode { system, light, dark }

class SettingsController extends ChangeNotifier with WidgetsBindingObserver {
  SettingsController(this._repository);

  final SettingsRepository _repository;

  static const String _localeKey = 'settings_locale';
  static const String _themeKey = 'settings_theme';
  static const String _use24HourKey = 'settings_24h';
  static const String _notificationsRequestedKey = 'settings_notifications_requested';
  static const String _notificationsGrantedKey = 'settings_notifications_granted';
  static const String _onboardingDoneKey = 'settings_onboarding_done';

  Locale? _locale;
  AppThemeMode _themeMode = AppThemeMode.system;
  bool _use24Hour = true;
  bool _notificationsRequested = false;
  bool _notificationsGranted = false;
  bool _onboardingDone = false;

  /// Fired after the language changed (used to re-render notifications).
  VoidCallback? onLocaleChanged;

  Locale? get locale => _locale;
  AppThemeMode get themeMode => _themeMode;
  bool get use24Hour => _use24Hour;
  bool get notificationsRequested => _notificationsRequested;
  bool get notificationsGranted => _notificationsGranted;

  /// True once the first-run permission screen has been completed.
  bool get onboardingDone => _onboardingDone;

  /// The locale that is actually displayed ("system" resolves to the phone
  /// language, falling back to Turkish).
  Locale get effectiveLocale {
    final Locale? chosen = _locale;
    if (chosen != null) return chosen;
    final Locale system = WidgetsBinding.instance.platformDispatcher.locale;
    for (final Locale supported in AppLocalizations.supportedLocales) {
      if (supported.languageCode == system.languageCode) return supported;
    }
    return const Locale('tr');
  }

  Brightness get brightness {
    switch (_themeMode) {
      case AppThemeMode.light:
        return Brightness.light;
      case AppThemeMode.dark:
        return Brightness.dark;
      case AppThemeMode.system:
        return WidgetsBinding.instance.platformDispatcher.platformBrightness;
    }
  }

  void load() {
    final String? savedLocale = _repository.getString(_localeKey);
    if (savedLocale != null &&
        (savedLocale == 'tr' || savedLocale == 'en')) {
      _locale = Locale(savedLocale);
    }
    final String? savedTheme = _repository.getString(_themeKey);
    for (final AppThemeMode mode in AppThemeMode.values) {
      if (mode.name == savedTheme) {
        _themeMode = mode;
        break;
      }
    }
    _use24Hour = _repository.getBool(_use24HourKey) ?? true;
    _notificationsRequested =
        _repository.getBool(_notificationsRequestedKey) ?? false;
    _notificationsGranted =
        _repository.getBool(_notificationsGrantedKey) ?? false;
    _onboardingDone = _repository.getBool(_onboardingDoneKey) ?? false;

    Strings.use(effectiveLocale);
    WidgetsBinding.instance.addObserver(this);
  }

  Future<void> setLocale(Locale? locale) async {
    if (_locale?.languageCode == locale?.languageCode) return;
    _locale = locale;
    Strings.use(effectiveLocale);
    await _repository.setString(_localeKey, locale?.languageCode);
    notifyListeners();
    onLocaleChanged?.call();
  }

  Future<void> setThemeMode(AppThemeMode mode) async {
    if (_themeMode == mode) return;
    _themeMode = mode;
    await _repository.setString(_themeKey, mode.name);
    notifyListeners();
  }

  Future<void> setUse24Hour(bool value) async {
    if (_use24Hour == value) return;
    _use24Hour = value;
    await _repository.setBool(_use24HourKey, value);
    notifyListeners();
  }

  Future<void> setNotificationPermission({
    required bool requested,
    required bool granted,
  }) async {
    _notificationsRequested = requested;
    _notificationsGranted = granted;
    await _repository.setBool(_notificationsRequestedKey, requested);
    await _repository.setBool(_notificationsGrantedKey, granted);
    notifyListeners();
  }

  Future<void> completeOnboarding() async {
    if (_onboardingDone) return;
    _onboardingDone = true;
    await _repository.setBool(_onboardingDoneKey, true);
    notifyListeners();
  }

  @override
  void didChangePlatformBrightness() {
    if (_themeMode == AppThemeMode.system) notifyListeners();
  }

  @override
  void didChangeLocales(List<Locale>? locales) {
    if (_locale == null) {
      Strings.use(effectiveLocale);
      notifyListeners();
      onLocaleChanged?.call();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
