import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../l10n/app_strings.dart';
import '../notifications/notification_service.dart';
import '../state/settings_controller.dart';
import '../widgets/app_card.dart';
import '../widgets/permission_helpers.dart';

/// First-run screen: explains the app and asks for the two permissions that
/// reminders depend on (notifications + exact alarms on Android).
///
/// The prompts are triggered automatically once the screen is visible — the
/// user only has to answer the system dialogs — but every permission also has
/// a manual button so a denied one can be requested again.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  bool? _notificationsGranted;
  bool? _alarmGranted;
  bool _asking = false;
  bool _autoAsked = false;

  bool get _isAndroid => defaultTargetPlatform == TargetPlatform.android;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _autoAsk());
  }

  /// Asks for the permissions as soon as the screen appears, one after the
  /// other, so the user never sees an empty screen with nothing to do.
  Future<void> _autoAsk() async {
    if (_autoAsked || !mounted) return;
    _autoAsked = true;
    await Future<void>.delayed(const Duration(milliseconds: 650));
    if (!mounted) return;

    await _askNotifications();
    if (!mounted || !_isAndroid) return;

    await Future<void>.delayed(const Duration(milliseconds: 450));
    if (!mounted) return;
    await _askAlarms();
  }

  Future<void> _askNotifications() async {
    if (_asking) return;
    setState(() => _asking = true);
    final NotificationService notifications = context.read<NotificationService>();
    final SettingsController settings = context.read<SettingsController>();

    bool granted = false;
    try {
      granted = await notifications.requestPermissions();
    } catch (error) {
      debugPrint('requestPermissions failed: $error');
    }
    await settings.setNotificationPermission(
      requested: true,
      granted: granted,
    );

    if (!mounted) return;
    setState(() {
      _notificationsGranted = granted;
      _asking = false;
    });

    if (!granted) {
      // Sistem diyaloğu yalnızca bir kez gösterilir; kullanıcıyı ayarlara götür.
      await offerOpenSettings(context);
    }
  }

  Future<void> _askAlarms() async {
    if (_asking) return;
    setState(() => _asking = true);
    bool granted = false;
    try {
      granted = await context.read<NotificationService>().requestExactAlarms();
    } catch (error) {
      debugPrint('requestExactAlarms failed: $error');
    }
    if (!mounted) return;
    setState(() {
      _alarmGranted = granted;
      _asking = false;
    });
  }

  Future<void> _finish() async {
    await context.read<SettingsController>().completeOnboarding();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final AppColors colors = AppColors.of(context);
    final double bottomInset = MediaQuery.viewPaddingOf(context).bottom;

    return CupertinoPageScaffold(
      backgroundColor: colors.groupedBackground,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: <Widget>[
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
                children: <Widget>[
                  Center(child: _AppMark(colors: colors)),
                  const SizedBox(height: 26),
                  Text(
                    l10n.t('onboardingTitle'),
                    textAlign: TextAlign.center,
                    style: AppText.largeTitle.copyWith(color: colors.label),
                  ),
                  const SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text(
                      l10n.t('onboardingBody'),
                      textAlign: TextAlign.center,
                      style: AppText.callout.copyWith(
                        color: colors.secondaryLabel,
                        height: 1.35,
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  _PermissionCard(
                    icon: CupertinoIcons.bell,
                    color: colors.accent,
                    title: l10n.t('onboardingNotificationsTitle'),
                    body: l10n.t('onboardingNotificationsBody'),
                    granted: _notificationsGranted,
                    actionLabel: l10n.t('onboardingAllow'),
                    grantedLabel: l10n.t('onboardingGranted'),
                    onPressed: _asking ? null : () => _askNotifications(),
                  ),
                  if (_isAndroid) ...<Widget>[
                    const SizedBox(height: 12),
                    _PermissionCard(
                      icon: CupertinoIcons.alarm,
                      color: colors.orange,
                      title: l10n.t('onboardingAlarmTitle'),
                      body: l10n.t('onboardingAlarmBody'),
                      granted: _alarmGranted,
                      actionLabel: l10n.t('onboardingAllow'),
                      grantedLabel: l10n.t('onboardingGranted'),
                      onPressed: _asking ? null : _askAlarms,
                    ),
                  ],
                  const SizedBox(height: 20),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text(
                      l10n.t('onboardingFooter'),
                      textAlign: TextAlign.center,
                      style: AppText.footnote.copyWith(
                        color: colors.tertiaryLabel,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: EdgeInsets.fromLTRB(20, 12, 20, 16 + bottomInset),
              decoration: BoxDecoration(
                color: colors.groupedBackground,
                border: Border(
                  top: BorderSide(color: colors.separator, width: 0.5),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  SizedBox(
                    width: double.infinity,
                    child: CupertinoButton.filled(
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      borderRadius: BorderRadius.circular(16),
                      onPressed: _finish,
                      child: Text(
                        l10n.t('onboardingStart'),
                        style: AppText.headline.copyWith(
                          color: CupertinoColors.white,
                          fontSize: 17,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  CupertinoButton(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    onPressed: _finish,
                    child: Text(
                      l10n.t('onboardingSkip'),
                      style: AppText.subhead.copyWith(color: colors.accent),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Rounded gradient "app mark" that mirrors the launcher icon.
class _AppMark extends StatelessWidget {
  const _AppMark({required this.colors});

  final AppColors colors;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 96,
      height: 96,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: colors.accent.withValues(alpha: 0.32),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Image.asset(
          'assets/icon/app_icon_small.png',
          width: 96,
          height: 96,
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}

class _PermissionCard extends StatelessWidget {
  const _PermissionCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.body,
    required this.granted,
    required this.actionLabel,
    required this.grantedLabel,
    required this.onPressed,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String body;
  final bool? granted;
  final String actionLabel;
  final String grantedLabel;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = AppColors.of(context);
    final bool? state = granted;

    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 21, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: AppText.headline.copyWith(
                    color: colors.label,
                    fontSize: 16.5,
                  ),
                ),
              ),
              if (state == true)
                Icon(CupertinoIcons.check_mark_circled_solid,
                    size: 22, color: colors.green)
              else if (state == false)
                Icon(CupertinoIcons.xmark_circle_fill,
                    size: 22, color: colors.red),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            body,
            style: AppText.subhead.copyWith(
              color: colors.secondaryLabel,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: CupertinoButton(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  borderRadius: BorderRadius.circular(12),
                  color: state == true
                      ? colors.green.withValues(alpha: 0.12)
                      : color.withValues(alpha: 0.12),
                  onPressed: state == true ? null : onPressed,
                  child: Text(
                    state == true ? grantedLabel : actionLabel,
                    style: AppText.subhead.copyWith(
                      color: state == true ? colors.green : color,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
