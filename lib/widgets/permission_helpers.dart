import 'package:app_settings/app_settings.dart';
import 'package:flutter/cupertino.dart';

import '../l10n/app_strings.dart';

/// Bir izin kalıcı olarak reddedildiğinde sistem diyaloğu bir daha gösterilmez.
/// Bu yardımcı, kullanıcıyı telefon ayarlarındaki ilgili sayfaya yönlendirir.
Future<void> offerOpenSettings(
  BuildContext context, {
  AppSettingsType type = AppSettingsType.notification,
}) async {
  final AppLocalizations l10n = context.l10n;
  final bool? open = await showCupertinoDialog<bool>(
    context: context,
    builder: (BuildContext dialogContext) {
      return CupertinoAlertDialog(
        title: Text(l10n.t('permissionDeniedTitle')),
        content: Text(l10n.t('permissionDeniedBody')),
        actions: <Widget>[
          CupertinoDialogAction(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.t('cancel')),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.t('openSystemSettings')),
          ),
        ],
      );
    },
  );

  if (open == true) {
    await AppSettings.openAppSettings(type: type);
  }
}
