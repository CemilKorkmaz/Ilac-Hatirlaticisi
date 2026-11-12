import 'package:flutter/cupertino.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'core/app_theme.dart';
import 'l10n/app_strings.dart';
import 'screens/home_shell.dart';
import 'screens/onboarding_screen.dart';
import 'state/settings_controller.dart';

class IlacApp extends StatelessWidget {
  const IlacApp({super.key});

  @override
  Widget build(BuildContext context) {
    final SettingsController settings = context.watch<SettingsController>();
    final Locale locale = settings.effectiveLocale;

    // Keep non-widget code (notifications) in sync with the UI language.
    Strings.use(locale);

    return CupertinoApp(
      title: 'İlaç Hatırlatıcı',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(settings.brightness),
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        AppLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      localeResolutionCallback: (
        Locale? deviceLocale,
        Iterable<Locale> supportedLocales,
      ) {
        for (final Locale supported in supportedLocales) {
          if (supported.languageCode == deviceLocale?.languageCode) {
            return supported;
          }
        }
        return const Locale('tr');
      },
      home: settings.onboardingDone
          ? const HomeShell()
          : const OnboardingScreen(),
    );
  }
}
