import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Lightweight localisation layer (Turkish + English).
///
/// Deliberately dependency-free (no code generation, no ARB files) so the
/// project stays easy to read and to extend: add a key to `_tr` and `_en`.
class AppLocalizations {
  const AppLocalizations(this.locale);

  final Locale locale;

  static const List<Locale> supportedLocales = <Locale>[
    Locale('tr'),
    Locale('en'),
  ];

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations) ??
        const AppLocalizations(Locale('tr'));
  }

  bool get isTurkish => locale.languageCode == 'tr';

  /// Exposed so tests can assert that both languages define the same keys.
  @visibleForTesting
  static Map<String, String> tableFor(String languageCode) =>
      languageCode == 'tr' ? _tr : _en;

  /// Looks up a plain string. Falls back to Turkish, then to the key itself.
  String t(String key) {
    final Map<String, String> table = isTurkish ? _tr : _en;
    return table[key] ?? _tr[key] ?? key;
  }

  // ---------------------------------------------------------------------------
  // Parameterised strings
  // ---------------------------------------------------------------------------

  String takenOf(int taken, int total) => isTurkish
      ? '$taken / $total doz alındı'
      : '$taken of $total doses taken';

  String remaining(int count) => isTurkish
      ? (count == 1 ? '1 doz kaldı' : '$count doz kaldı')
      : (count == 1 ? '1 dose left' : '$count doses left');

  String medsCount(int count) =>
      isTurkish ? '$count ilaç' : (count == 1 ? '1 medication' : '$count medications');

  String dosesCount(int count) =>
      isTurkish ? '$count doz' : (count == 1 ? '1 dose' : '$count doses');

  String deleteMedicationBody(String name) => isTurkish
      ? '"$name" kalıcı olarak silinecek. Bu işlem geri alınamaz.'
      : '"$name" will be permanently deleted. This cannot be undone.';

  String atTime(String time) =>
      isTurkish ? 'saat $time' : 'at $time';

  /// "in 2 sa 15 dk" / "2 sa 15 dk sonra"
  String inDuration(String duration) =>
      isTurkish ? '$duration sonra' : 'in $duration';

  String duration(Duration d) {
    final int total = d.inMinutes.abs();
    final int days = total ~/ (60 * 24);
    final int hours = (total % (60 * 24)) ~/ 60;
    final int minutes = total % 60;
    final List<String> parts = <String>[];
    if (days > 0) parts.add(isTurkish ? '$days gün' : '$days d');
    if (hours > 0) parts.add(isTurkish ? '$hours sa' : '$hours h');
    if (minutes > 0 || parts.isEmpty) parts.add(isTurkish ? '$minutes dk' : '$minutes min');
    return parts.join(' ');
  }

  String notificationTitle() => isTurkish ? 'İlaç zamanı 💊' : 'Time for your medication 💊';

  String notificationBody(String name, String? dosage) {
    final String cleanDosage = (dosage ?? '').trim();
    if (isTurkish) {
      return cleanDosage.isEmpty
          ? '$name alma zamanı'
          : '$name ($cleanDosage) alma zamanı';
    }
    return cleanDosage.isEmpty
        ? 'Time to take $name'
        : 'Time to take $name ($cleanDosage)';
  }

  // ---------------------------------------------------------------------------
  // Calendars
  // ---------------------------------------------------------------------------

  List<String> get weekdaysShort => isTurkish
      ? const <String>['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz']
      : const <String>['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  List<String> get weekdaysLong => isTurkish
      ? const <String>['Pazartesi', 'Salı', 'Çarşamba', 'Perşembe', 'Cuma', 'Cumartesi', 'Pazar']
      : const <String>['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

  List<String> get months => isTurkish
      ? const <String>['Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran', 'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık']
      : const <String>['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];

  /// [weekday] follows [DateTime.weekday] (1 = Monday).
  String weekdayShortName(int weekday) => weekdaysShort[(weekday - 1) % 7];

  /// [weekday] follows [DateTime.weekday] (1 = Monday).
  String weekdayLongName(int weekday) => weekdaysLong[(weekday - 1) % 7];

  /// "12 Kasım 2026, Çarşamba" / "Wednesday, November 12, 2026"
  String fullDate(DateTime date) {
    final String month = months[date.month - 1];
    final String day = weekdayLongName(date.weekday);
    if (isTurkish) return '${date.day} $month ${date.year}, $day';
    return '$day, $month ${date.day}, ${date.year}';
  }

  /// Compact frequency summary, e.g. "Her gün" / "Pzt, Çar, Cum".
  String frequencySummary(Set<int> weekdays) {
    if (weekdays.isEmpty || weekdays.length >= 7) return t('daily');
    final List<int> sorted = weekdays.toList()..sort();
    return sorted.map(weekdayShortName).join(', ');
  }
}

extension AppLocalizationsX on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) =>
      AppLocalizations.supportedLocales
          .any((Locale l) => l.languageCode == locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) =>
      SynchronousFuture<AppLocalizations>(AppLocalizations(locale));

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

/// Holds the currently active translations so that non-widget code
/// (notifications, background work) can render localised text too.
class Strings {
  Strings._();

  static AppLocalizations current = const AppLocalizations(Locale('tr'));

  static void use(Locale locale) {
    current = AppLocalizations(locale);
  }
}

const Map<String, String> _tr = <String, String>{
  'onboardingTitle': 'Hoş geldin 👋',
  'onboardingBody':
      'Hatırlatmaların tam zamanında gelsin diye iki izne ihtiyacımız var. Aşağıdaki izinleri şimdi verebilirsin.',
  'onboardingNotificationsTitle': 'Bildirim izni',
  'onboardingNotificationsBody':
      'İlaç saatin geldiğinde kilit ekranında haber verebilmemiz için gerekli.',
  'onboardingAlarmTitle': 'Alarm izni',
  'onboardingAlarmBody':
      'Android\'in hatırlatmayı pil tasarrufuna takılmadan tam saatinde vermesi için gerekli.',
  'onboardingAllow': 'İzin ver',
  'onboardingGranted': 'İzin verildi',
  'onboardingStart': 'Başla',
  'onboardingSkip': 'Şimdi değil',
  'onboardingFooter':
      'İzinleri daha sonra Ayarlar → Hatırlatmalar bölümünden de verebilirsin.',
  'permissionDeniedTitle': 'İzin verilmedi',
  'permissionDeniedBody':
      'Sistem izin penceresi yalnızca bir kez gösterilir. Bildirimleri açmak için telefon ayarlarına gidebilirsin.',
  'openSystemSettings': 'Ayarları aç',
  'privacyPolicy': 'Gizlilik Politikası',
  'privacyIntro':
      'İlaç Hatırlatıcı hiçbir kişisel veri toplamaz, hiçbir sunucuya göndermez ve üçüncü taraflarla paylaşmaz.',
  'privacyBulletLocal':
      'Girdiğin ilaç, vitamin, doz ve saat bilgileri yalnızca telefonunda saklanır.',
  'privacyBulletNoInternet':
      'Uygulama internet izni istemez; içinde analitik, reklam veya izleme kodu yoktur.',
  'privacyBulletNoSharing': 'Hiçbir veri satılmaz, reklam amacıyla kullanılmaz.',
  'privacyBulletNotifications':
      'Hatırlatmalar telefonunun kendi bildirim sistemiyle, cihazında planlanır.',
  'privacyBulletDelete':
      'Uygulamayı sildiğinde ya da Ayarlar → Verileri sıfırla dediğinde tüm kayıtlar silinir.',
  'privacyBulletMedical':
      'Uygulama tıbbi tavsiye vermez; doz ve tedavi için doktoruna veya eczacına danış.',
  'privacyContact':
      'Sorular için: GitHub üzerinden issue açabilirsin (github.com/CemilKorkmaz/Ilac-Hatirlaticisi).',
  'privacyUpdated': 'Son güncelleme: 12 Kasım 2026',
  'appName': 'İlaç Hatırlatıcı',
  'tabToday': 'Bugün',
  'tabMeds': 'İlaçlar',
  'tabSettings': 'Ayarlar',
  'today': 'Bugün',
  'myMeds': 'İlaçlarım',
  'settingsTitle': 'Ayarlar',
  'greetingMorning': 'Günaydın',
  'greetingAfternoon': 'İyi günler',
  'greetingEvening': 'İyi akşamlar',
  'noDosesTitle': 'Bugün için doz yok',
  'noDosesBody': 'Bir ilaç ekleyip saatini belirlediğinde hatırlatmalar burada görünecek.',
  'noDosesCta': 'İlaç ekle',
  'noMedsTitle': 'Henüz ilaç eklenmedi',
  'noMedsBody': 'İlk ilacını veya vitaminini ekle; saatini biz hatırlatalım.',
  'noMedsCta': 'İlk ilacı ekle',
  'nextDose': 'Sıradaki doz',
  'nextDoseSoon': 'Şimdi',
  'allDoneTitle': 'Bugünü tamamladın 🎉',
  'allDoneBody': 'Tüm dozlarını aldın. Yarın yine hatırlatacağız.',
  'dosesHeader': 'Bugünkü dozlar',
  'doseTaken': 'Alındı',
  'doseSkipped': 'Atlandı',
  'dosePending': 'Bekliyor',
  'takeIt': 'Aldım',
  'skipIt': 'Atla',
  'undo': 'Geri al',
  'addMedication': 'İlaç ekle',
  'editMedication': 'İlacı düzenle',
  'cancel': 'Vazgeç',
  'save': 'Kaydet',
  'delete': 'Sil',
  'done': 'Bitti',
  'close': 'Kapat',
  'nameLabel': 'İlaç adı',
  'namePlaceholder': 'Örn. Vitamin D3',
  'dosageLabel': 'Doz',
  'dosagePlaceholder': 'Örn. 1 tablet, 500 mg',
  'notesLabel': 'Not',
  'notesPlaceholder': 'Örn. Tok karnına',
  'typeLabel': 'Tür',
  'timesLabel': 'Saatler',
  'frequencyLabel': 'Sıklık',
  'addTime': 'Saat ekle',
  'daily': 'Her gün',
  'specificDays': 'Belirli günler',
  'reminderOn': 'Hatırlatma açık',
  'reminderOff': 'Hatırlatma kapalı',
  'errorName': 'Lütfen bir ilaç adı gir.',
  'errorTime': 'En az bir saat eklemelisin.',
  'errorWeekdays': 'En az bir gün seçmelisin.',
  'deleteMedicationTitle': 'İlaç silinsin mi?',
  'languageTitle': 'Dil',
  'systemLanguage': 'Sistem',
  'turkishLanguage': 'Türkçe',
  'englishLanguage': 'English',
  'appearanceTitle': 'Görünüm',
  'themeSystem': 'Sistem',
  'themeLight': 'Açık',
  'themeDark': 'Koyu',
  'timeFormatTitle': 'Saat biçimi',
  'use24Hour': '24 saat formatı',
  'notificationsTitle': 'Bildirimler',
  'notificationsAllowed': 'İzin verildi',
  'notificationsDenied': 'İzin verilmedi',
  'notificationsUnknown': 'Henüz sorulmadı',
  'enableNotifications': 'Bildirim iznini iste',
  'notificationsDialogTitle': 'Bildirimlere izin ver',
  'notificationsDialogBody':
      'İlaç saatlerini kaçırmaman için hatırlatma gönderebilmemiz gerekiyor. İzin vermek ister misin?',
  'openSettingsHint':
      'İzin verilmediyse telefon Ayarlar > Bildirimler bölümünden bu uygulama için bildirimleri açabilirsin.',
  'exactAlarmTitle': 'Kesin alarm izni',
  'exactAlarmBody':
      'Android, pil tasarrufu nedeniyle hatırlatmayı birkaç dakika geciktirebilir. Kesin alarm izni vererek doz saatini tam zamanında alabilirsin.',
  'dataTitle': 'Veriler',
  'resetData': 'Tüm verileri sıfırla',
  'resetDataTitle': 'Her şey silinsin mi?',
  'resetDataBody':
      'Tüm ilaçlar ve doz kayıtları silinecek. Bu işlem geri alınamaz.',
  'resetDone': 'Tüm veriler silindi.',
  'aboutTitle': 'Hakkında',
  'versionLabel': 'Sürüm',
  'disclaimerTitle': 'Önemli not',
  'disclaimerBody':
      'Bu uygulama yalnızca hatırlatma yapar; tıbbi tavsiye vermez. İlaç dozlarını ve saatlerini mutlaka doktoruna veya eczacına danışarak belirle.',
  'swipeHint': 'Silmek için kartı sola kaydır.',
  'settingsNotifications': 'Hatırlatmalar',
  'noDosesYet': 'Saat eklenmedi',
  'todayDosesEmptyShort': 'Doz yok',
  'notificationsOffTitle': 'Bildirimler kapalı görünüyor',
  'notificationsOffBody':
      'Hatırlatmaların görünmesi için bildirim iznini açman gerekiyor.',
  'enableAction': 'Aç',
  'deletedMedication': 'İlaç silindi',
  'permissionGranted': 'Bildirim izni verildi 🎉',
  'permissionDenied': 'Bildirim izni verilmedi',
  'kindPill': 'Tablet / Hap',
  'kindSyrup': 'Şurup',
  'kindDrops': 'Damla',
  'kindInjection': 'İğne',
  'kindVitamin': 'Vitamin',
  'kindOther': 'Diğer',
};

const Map<String, String> _en = <String, String>{
  'onboardingTitle': 'Welcome 👋',
  'onboardingBody':
      'We need two permissions so your reminders always arrive on time. You can grant them right here.',
  'onboardingNotificationsTitle': 'Allow notifications',
  'onboardingNotificationsBody':
      'So we can show a reminder on your lock screen when a dose is due.',
  'onboardingAlarmTitle': 'Allow exact alarms',
  'onboardingAlarmBody':
      'Lets Android deliver your reminder exactly on time instead of delaying it to save battery.',
  'onboardingAllow': 'Allow',
  'onboardingGranted': 'Allowed',
  'onboardingStart': 'Get started',
  'onboardingSkip': 'Not now',
  'onboardingFooter':
      'You can also grant these later from Settings → Reminders.',
  'permissionDeniedTitle': 'Permission denied',
  'permissionDeniedBody':
      'The system prompt only appears once. You can enable notifications from your phone settings.',
  'openSystemSettings': 'Open settings',
  'privacyPolicy': 'Privacy Policy',
  'privacyIntro':
      'Medicine Reminder collects no personal data, sends nothing to a server, and shares nothing with third parties.',
  'privacyBulletLocal':
      'The medications, vitamins, doses and times you enter are stored only on your phone.',
  'privacyBulletNoInternet':
      'The app requests no internet permission and contains no analytics, ads or trackers.',
  'privacyBulletNoSharing': 'No data is sold or used for advertising.',
  'privacyBulletNotifications':
      'Reminders are scheduled on your device using the system notification service.',
  'privacyBulletDelete':
      'Uninstalling the app or using Settings → Reset data deletes every record.',
  'privacyBulletMedical':
      'This app does not give medical advice; confirm doses and treatment with your doctor or pharmacist.',
  'privacyContact':
      'Questions: open an issue on GitHub (github.com/CemilKorkmaz/Ilac-Hatirlaticisi).',
  'privacyUpdated': 'Last updated: 12 November 2026',
  'appName': 'Med Reminder',
  'tabToday': 'Today',
  'tabMeds': 'Meds',
  'tabSettings': 'Settings',
  'today': 'Today',
  'myMeds': 'My medications',
  'settingsTitle': 'Settings',
  'greetingMorning': 'Good morning',
  'greetingAfternoon': 'Good afternoon',
  'greetingEvening': 'Good evening',
  'noDosesTitle': 'No doses today',
  'noDosesBody': 'Add a medication and a time — your reminders will show up here.',
  'noDosesCta': 'Add medication',
  'noMedsTitle': 'No medications yet',
  'noMedsBody': 'Add your first medication or vitamin and we will remind you.',
  'noMedsCta': 'Add the first one',
  'nextDose': 'Next dose',
  'nextDoseSoon': 'Now',
  'allDoneTitle': 'All done for today 🎉',
  'allDoneBody': 'You took every dose. We will remind you again tomorrow.',
  'dosesHeader': "Today's doses",
  'doseTaken': 'Taken',
  'doseSkipped': 'Skipped',
  'dosePending': 'Pending',
  'takeIt': 'Taken',
  'skipIt': 'Skip',
  'undo': 'Undo',
  'addMedication': 'Add medication',
  'editMedication': 'Edit medication',
  'cancel': 'Cancel',
  'save': 'Save',
  'delete': 'Delete',
  'done': 'Done',
  'close': 'Close',
  'nameLabel': 'Medication name',
  'namePlaceholder': 'e.g. Vitamin D3',
  'dosageLabel': 'Dosage',
  'dosagePlaceholder': 'e.g. 1 tablet, 500 mg',
  'notesLabel': 'Note',
  'notesPlaceholder': 'e.g. after food',
  'typeLabel': 'Type',
  'timesLabel': 'Times',
  'frequencyLabel': 'Frequency',
  'addTime': 'Add time',
  'daily': 'Every day',
  'specificDays': 'Specific days',
  'reminderOn': 'Reminder on',
  'reminderOff': 'Reminder off',
  'errorName': 'Please enter a medication name.',
  'errorTime': 'Add at least one time.',
  'errorWeekdays': 'Pick at least one day.',
  'deleteMedicationTitle': 'Delete medication?',
  'languageTitle': 'Language',
  'systemLanguage': 'System',
  'turkishLanguage': 'Türkçe',
  'englishLanguage': 'English',
  'appearanceTitle': 'Appearance',
  'themeSystem': 'System',
  'themeLight': 'Light',
  'themeDark': 'Dark',
  'timeFormatTitle': 'Time format',
  'use24Hour': '24-hour time',
  'notificationsTitle': 'Notifications',
  'notificationsAllowed': 'Allowed',
  'notificationsDenied': 'Not allowed',
  'notificationsUnknown': 'Not requested yet',
  'enableNotifications': 'Request notification permission',
  'notificationsDialogTitle': 'Allow notifications',
  'notificationsDialogBody':
      'We need permission to send reminders so you never miss a dose. Allow notifications?',
  'openSettingsHint':
      'If you denied it, you can enable notifications for this app in your phone Settings > Notifications.',
  'exactAlarmTitle': 'Exact alarm permission',
  'exactAlarmBody':
      'Android may delay reminders to save battery. Grant the exact alarm permission to be notified right on time.',
  'dataTitle': 'Data',
  'resetData': 'Reset all data',
  'resetDataTitle': 'Delete everything?',
  'resetDataBody':
      'All medications and dose records will be deleted. This cannot be undone.',
  'resetDone': 'All data deleted.',
  'aboutTitle': 'About',
  'versionLabel': 'Version',
  'disclaimerTitle': 'Important',
  'disclaimerBody':
      'This app only reminds you; it does not give medical advice. Always confirm doses and times with your doctor or pharmacist.',
  'swipeHint': 'Swipe a card to the left to delete it.',
  'settingsNotifications': 'Reminders',
  'noDosesYet': 'No times added',
  'todayDosesEmptyShort': 'No doses',
  'notificationsOffTitle': 'Notifications look disabled',
  'notificationsOffBody':
      'You need to allow notifications for reminders to appear.',
  'enableAction': 'Enable',
  'deletedMedication': 'Medication deleted',
  'permissionGranted': 'Notification permission granted 🎉',
  'permissionDenied': 'Notification permission denied',
  'kindPill': 'Pill / Tablet',
  'kindSyrup': 'Syrup',
  'kindDrops': 'Drops',
  'kindInjection': 'Injection',
  'kindVitamin': 'Vitamin',
  'kindOther': 'Other',
};
