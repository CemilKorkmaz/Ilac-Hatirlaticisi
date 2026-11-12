import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../l10n/app_strings.dart';
import '../notifications/notification_service.dart';
import '../state/medication_controller.dart';
import '../state/settings_controller.dart';
import '../widgets/app_card.dart';
import '../widgets/toast.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static const String appVersion = '1.0.0';

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final AppColors colors = AppColors.of(context);
    final SettingsController settings = context.watch<SettingsController>();
    final MedicationController medications =
        context.watch<MedicationController>();

    final String notificationStatus = settings.notificationsGranted
        ? l10n.t('notificationsAllowed')
        : settings.notificationsRequested
            ? l10n.t('notificationsDenied')
            : l10n.t('notificationsUnknown');

    return CupertinoPageScaffold(
      child: CustomScrollView(
        slivers: <Widget>[
          CupertinoSliverNavigationBar(
            largeTitle: Text(l10n.t('settingsTitle')),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 48),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  SectionHeader(l10n.t('languageTitle')),
                  _SettingsGroup(
                    children: <Widget>[
                      _SettingsRow(
                        icon: CupertinoIcons.globe,
                        title: l10n.t('systemLanguage'),
                        showCheck: settings.locale == null,
                        onTap: () => settings.setLocale(null),
                      ),
                      _SettingsRow(
                        icon: CupertinoIcons.globe,
                        title: l10n.t('turkishLanguage'),
                        showCheck: settings.locale?.languageCode == 'tr',
                        onTap: () => settings.setLocale(const Locale('tr')),
                      ),
                      _SettingsRow(
                        icon: CupertinoIcons.globe,
                        title: l10n.t('englishLanguage'),
                        showCheck: settings.locale?.languageCode == 'en',
                        onTap: () => settings.setLocale(const Locale('en')),
                      ),
                    ],
                  ),
                  SectionHeader(l10n.t('appearanceTitle')),
                  _SettingsGroup(
                    children: <Widget>[
                      _SettingsRow(
                        icon: CupertinoIcons.moon,
                        title: l10n.t('themeSystem'),
                        showCheck: settings.themeMode == AppThemeMode.system,
                        onTap: () =>
                            settings.setThemeMode(AppThemeMode.system),
                      ),
                      _SettingsRow(
                        icon: CupertinoIcons.sun_max,
                        title: l10n.t('themeLight'),
                        showCheck: settings.themeMode == AppThemeMode.light,
                        onTap: () =>
                            settings.setThemeMode(AppThemeMode.light),
                      ),
                      _SettingsRow(
                        icon: CupertinoIcons.moon_fill,
                        title: l10n.t('themeDark'),
                        showCheck: settings.themeMode == AppThemeMode.dark,
                        onTap: () => settings.setThemeMode(AppThemeMode.dark),
                      ),
                    ],
                  ),
                  SectionHeader(l10n.t('timeFormatTitle')),
                  _SettingsGroup(
                    children: <Widget>[
                      _SettingsRow(
                        icon: CupertinoIcons.clock,
                        title: l10n.t('use24Hour'),
                        trailing: CupertinoSwitch(
                          value: settings.use24Hour,
                          activeTrackColor: colors.green,
                          onChanged: settings.setUse24Hour,
                        ),
                      ),
                    ],
                  ),
                  SectionHeader(l10n.t('settingsNotifications')),
                  _SettingsGroup(
                    children: <Widget>[
                      _SettingsRow(
                        icon: CupertinoIcons.bell,
                        title: l10n.t('notificationsTitle'),
                        subtitle: notificationStatus,
                        subtitleColor: settings.notificationsGranted
                            ? colors.green
                            : settings.notificationsRequested
                                ? colors.red
                                : colors.secondaryLabel,
                      ),
                      _SettingsRow(
                        icon: CupertinoIcons.bell,
                        title: l10n.t('enableNotifications'),
                        onTap: () => _requestPermission(
                          context,
                          settings,
                          context.read<NotificationService>(),
                        ),
                      ),
                      _SettingsRow(
                        icon: CupertinoIcons.arrow_clockwise,
                        title: l10n.t('sendTestNotification'),
                        onTap: () => _sendTestNotification(
                          context,
                          settings,
                          context.read<NotificationService>(),
                        ),
                      ),
                      if (defaultTargetPlatform == TargetPlatform.android)
                        _SettingsRow(
                          icon: CupertinoIcons.alarm,
                          title: l10n.t('exactAlarmTitle'),
                          subtitle: l10n.t('exactAlarmBody'),
                          onTap: () =>
                              context.read<NotificationService>()
                                  .requestExactAlarms(),
                        ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(6, 10, 6, 0),
                    child: Text(
                      l10n.t('openSettingsHint'),
                      style: AppText.footnote.copyWith(
                        color: colors.tertiaryLabel,
                        height: 1.3,
                      ),
                    ),
                  ),
                  SectionHeader(l10n.t('dataTitle')),
                  _SettingsGroup(
                    children: <Widget>[
                      _SettingsRow(
                        icon: CupertinoIcons.trash,
                        title: l10n.t('resetData'),
                        destructive: true,
                        onTap: () => _resetData(context, medications),
                      ),
                    ],
                  ),
                  SectionHeader(l10n.t('aboutTitle')),
                  _SettingsGroup(
                    children: <Widget>[
                      _SettingsRow(
                        icon: CupertinoIcons.info_circle,
                        title: l10n.t('versionLabel'),
                        value: appVersion,
                        onTap: null,
                      ),
                      _SettingsRow(
                        icon: CupertinoIcons.doc_text,
                        title: l10n.t('disclaimerTitle'),
                        subtitle: l10n.t('disclaimerBody'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    l10n.t('appName'),
                    textAlign: TextAlign.center,
                    style: AppText.footnote.copyWith(
                      color: colors.tertiaryLabel,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _requestPermission(
    BuildContext context,
    SettingsController settings,
    NotificationService notifications,
  ) async {
    final bool granted = await notifications.requestPermissions();
    await settings.setNotificationPermission(requested: true, granted: granted);
    if (!context.mounted) return;
    showToast(
      context,
      granted
          ? context.l10n.t('permissionGranted')
          : context.l10n.t('permissionDenied'),
    );
  }

  Future<void> _sendTestNotification(
    BuildContext context,
    SettingsController settings,
    NotificationService notifications,
  ) async {
    if (!settings.notificationsGranted) {
      final bool granted = await notifications.requestPermissions();
      await settings.setNotificationPermission(
        requested: true,
        granted: granted,
      );
    }
    final AppLocalizations l10n = Strings.current;
    final bool shown = await notifications.showTest(
      ReminderText(l10n.t('testNotificationTitle'), l10n.testNotificationBody()),
    );
    if (!context.mounted) return;
    showToast(
      context,
      shown ? context.l10n.t('testSent') : context.l10n.t('permissionDenied'),
    );
  }

  Future<void> _resetData(
    BuildContext context,
    MedicationController medications,
  ) async {
    final AppLocalizations l10n = context.l10n;
    final bool? confirmed = await showCupertinoDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return CupertinoAlertDialog(
          title: Text(l10n.t('resetDataTitle')),
          content: Text(l10n.t('resetDataBody')),
          actions: <Widget>[
            CupertinoDialogAction(
              isDefaultAction: true,
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.t('cancel')),
            ),
            CupertinoDialogAction(
              isDestructiveAction: true,
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.t('resetData')),
            ),
          ],
        );
      },
    );
    if (confirmed != true) return;
    await medications.resetAll();
    if (!context.mounted) return;
    showToast(context, l10n.t('resetDone'));
  }
}

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = AppColors.of(context);
    final List<Widget> rows = <Widget>[];
    for (int i = 0; i < children.length; i++) {
      if (i > 0) {
        rows.add(
          Container(
            height: 0.6,
            margin: const EdgeInsets.only(left: 46),
            color: colors.separator,
          ),
        );
      }
      rows.add(children[i]);
    }
    return AppCard(
      padding: EdgeInsets.zero,
      radius: 18,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Column(children: rows),
      ),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.title,
    this.icon,
    this.subtitle,
    this.subtitleColor,
    this.value,
    this.showCheck = false,
    this.trailing,
    this.onTap,
    this.destructive = false,
  });

  final String title;
  final IconData? icon;
  final String? subtitle;
  final Color? subtitleColor;
  final String? value;
  final bool showCheck;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = AppColors.of(context);
    final Color titleColor = destructive ? colors.red : colors.label;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, subtitle == null ? 13 : 11, 12, subtitle == null ? 13 : 11),
        child: Row(
          children: <Widget>[
            if (icon != null) ...<Widget>[
              Icon(
                icon,
                size: 19,
                color: destructive ? colors.red : colors.accent,
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    title,
                    style: AppText.body.copyWith(
                      color: titleColor,
                      fontSize: 16,
                    ),
                  ),
                  if (subtitle != null) ...<Widget>[
                    const SizedBox(height: 3),
                    Text(
                      subtitle!,
                      style: AppText.footnote.copyWith(
                        color: subtitleColor ?? colors.secondaryLabel,
                        height: 1.25,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (value != null)
              Text(
                value!,
                style: AppText.footnote.copyWith(color: colors.secondaryLabel),
              ),
            if (showCheck)
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: Icon(
                  CupertinoIcons.check_mark,
                  size: 17,
                  color: colors.accent,
                ),
              ),
            if (trailing != null) trailing!,
            if (onTap != null)
              Padding(
                padding: const EdgeInsets.only(left: 6),
                child: Icon(
                  CupertinoIcons.chevron_forward,
                  size: 16,
                  color: colors.tertiaryLabel,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
