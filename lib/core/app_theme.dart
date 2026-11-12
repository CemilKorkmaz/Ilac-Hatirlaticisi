import 'package:flutter/cupertino.dart';

/// iOS-like palette. Every colour is defined explicitly for light and dark so
/// the app looks identical to a native iOS app on both platforms.
class AppColors {
  const AppColors({required this.isDark});

  final bool isDark;

  static AppColors of(BuildContext context) =>
      AppColors(isDark: CupertinoTheme.brightnessOf(context) == Brightness.dark);

  Color get groupedBackground =>
      isDark ? const Color(0xFF000000) : const Color(0xFFF2F2F7);
  Color get card => isDark ? const Color(0xFF1C1C1E) : const Color(0xFFFFFFFF);
  Color get elevated => isDark ? const Color(0xFF2C2C2E) : const Color(0xFFFFFFFF);
  Color get fill => isDark ? const Color(0xFF2C2C2E) : const Color(0xFFF2F2F7);
  Color get separator =>
      isDark ? const Color(0xFF38383A) : const Color(0xFFE5E5EA);
  Color get label => isDark ? const Color(0xFFFFFFFF) : const Color(0xFF000000);
  Color get secondaryLabel =>
      isDark ? const Color(0x99EBEBF5) : const Color(0x993C3C43);
  Color get tertiaryLabel =>
      isDark ? const Color(0x4DEBEBF5) : const Color(0x4D3C3C43);

  Color get accent => isDark ? const Color(0xFF0A84FF) : const Color(0xFF007AFF);
  Color get green => isDark ? const Color(0xFF30D158) : const Color(0xFF34C759);
  Color get red => isDark ? const Color(0xFFFF453A) : const Color(0xFFFF3B30);
  Color get orange => isDark ? const Color(0xFFFF9F0A) : const Color(0xFFFF9500);
  Color get purple => isDark ? const Color(0xFFBF5AF2) : const Color(0xFFAF52DE);
  Color get teal => isDark ? const Color(0xFF40C8E0) : const Color(0xFF30B0C7);
  Color get pink => isDark ? const Color(0xFFFF375F) : const Color(0xFFFF2D55);
  Color get yellow => isDark ? const Color(0xFFFFD60A) : const Color(0xFFFFCC00);
  Color get indigo => isDark ? const Color(0xFF5E5CE6) : const Color(0xFF5856D6);

  List<Color> get accentGradient => isDark
      ? const <Color>[Color(0xFF0A84FF), Color(0xFF5E5CE6)]
      : const <Color>[Color(0xFF0A84FF), Color(0xFF5856D6)];

  List<BoxShadow> get cardShadow => isDark
      ? const <BoxShadow>[]
      : const <BoxShadow>[
          BoxShadow(
            color: Color(0x0D000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ];
}

/// Typography that follows the iOS text styles.
class AppText {
  const AppText._();

  static const TextStyle largeTitle = TextStyle(
    fontSize: 32,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.7,
    height: 1.15,
  );
  static const TextStyle title1 = TextStyle(
    fontSize: 26,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.6,
  );
  static const TextStyle title2 = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.4,
  );
  static const TextStyle headline = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.4,
  );
  static const TextStyle body = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w400,
    letterSpacing: -0.4,
  );
  static const TextStyle callout = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w400,
    letterSpacing: -0.3,
  );
  static const TextStyle subhead = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w400,
    letterSpacing: -0.2,
  );
  static const TextStyle footnote = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    letterSpacing: -0.1,
  );
  static const TextStyle caption = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
  );
  static const TextStyle tabular = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.3,
    fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
  );
}

class AppTheme {
  const AppTheme._();

  static CupertinoThemeData build(Brightness brightness) {
    final bool isDark = brightness == Brightness.dark;
    final AppColors colors = AppColors(isDark: isDark);
    return CupertinoThemeData(
      brightness: brightness,
      primaryColor: colors.accent,
      primaryContrastingColor: CupertinoColors.white,
      scaffoldBackgroundColor: colors.groupedBackground,
      barBackgroundColor: isDark
          ? const Color(0xF21C1C1E)
          : const Color(0xF2F9F9F9),
      textTheme: CupertinoTextThemeData(
        textStyle: AppText.body.copyWith(color: colors.label),
        actionTextStyle: AppText.body.copyWith(color: colors.accent),
        navActionTextStyle: AppText.body.copyWith(color: colors.accent),
        navTitleTextStyle: AppText.headline.copyWith(color: colors.label),
        navLargeTitleTextStyle:
            AppText.largeTitle.copyWith(color: colors.label),
        tabLabelTextStyle: AppText.caption,
        pickerTextStyle: AppText.title2.copyWith(color: colors.label),
        dateTimePickerTextStyle: AppText.title2.copyWith(color: colors.label),
      ),
    );
  }
}
