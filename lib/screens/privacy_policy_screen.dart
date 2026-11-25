import 'package:flutter/cupertino.dart';

import '../core/app_theme.dart';
import '../l10n/app_strings.dart';

/// Uygulama içinden erişilebilen gizlilik politikası.
///
/// Mağaza formlarındaki (Play Data Safety / App Store Privacy) beyanlarla
/// aynı içeriği anlatır: uygulama hiçbir veri toplamaz, her şey cihazda kalır.
class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  static Future<void> open(BuildContext context) {
    return Navigator.of(context).push<void>(
      CupertinoPageRoute<void>(
        builder: (BuildContext context) => const PrivacyPolicyScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final AppColors colors = AppColors.of(context);

    final List<String> bullets = <String>[
      l10n.t('privacyBulletLocal'),
      l10n.t('privacyBulletNoInternet'),
      l10n.t('privacyBulletNoSharing'),
      l10n.t('privacyBulletNotifications'),
      l10n.t('privacyBulletDelete'),
      l10n.t('privacyBulletMedical'),
    ];

    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: Text(l10n.t('privacyPolicy')),
      ),
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
          children: <Widget>[
            Text(
              l10n.t('privacyIntro'),
              style: AppText.body.copyWith(color: colors.label, height: 1.4),
            ),
            const SizedBox(height: 20),
            for (final String bullet in bullets)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Padding(
                      padding: const EdgeInsets.only(top: 2, right: 10),
                      child: Icon(
                        CupertinoIcons.check_mark_circled,
                        size: 18,
                        color: colors.green,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        bullet,
                        style: AppText.subhead.copyWith(
                          color: colors.label,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 10),
            Text(
              l10n.t('privacyContact'),
              style: AppText.footnote.copyWith(
                color: colors.secondaryLabel,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              l10n.t('privacyUpdated'),
              style: AppText.footnote.copyWith(color: colors.tertiaryLabel),
            ),
          ],
        ),
      ),
    );
  }
}
