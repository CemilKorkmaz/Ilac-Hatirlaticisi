import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ilac_hatirlaticisi/l10n/app_strings.dart';

void main() {
  test('Turkish and English define exactly the same keys', () {
    final Set<String> tr = AppLocalizations.tableFor('tr').keys.toSet();
    final Set<String> en = AppLocalizations.tableFor('en').keys.toSet();

    expect(tr.difference(en), isEmpty, reason: 'Missing English keys');
    expect(en.difference(tr), isEmpty, reason: 'Missing Turkish keys');
  });

  test('no translation is empty', () {
    for (final String code in <String>['tr', 'en']) {
      AppLocalizations.tableFor(code).forEach((String key, String value) {
        expect(value.trim(), isNotEmpty, reason: 'Empty translation for $key');
      });
    }
  });

  test('lookups fall back to the key itself', () {
    const AppLocalizations tr = AppLocalizations(Locale('tr'));
    expect(tr.t('today'), 'Bugün');
    expect(tr.t('does_not_exist'), 'does_not_exist');

    const AppLocalizations en = AppLocalizations(Locale('en'));
    expect(en.t('today'), 'Today');
  });

  test('formats dates in both languages', () {
    final DateTime date = DateTime(2026, 11, 12);
    const AppLocalizations tr = AppLocalizations(Locale('tr'));
    const AppLocalizations en = AppLocalizations(Locale('en'));
    expect(tr.fullDate(date), '12 Kasım 2026, Perşembe');
    expect(en.fullDate(date), 'Thursday, November 12, 2026');
  });

  test('formats durations', () {
    const AppLocalizations tr = AppLocalizations(Locale('tr'));
    const AppLocalizations en = AppLocalizations(Locale('en'));
    expect(tr.duration(const Duration(hours: 2, minutes: 15)), '2 sa 15 dk');
    expect(en.duration(const Duration(hours: 2, minutes: 15)), '2 h 15 min');
    expect(tr.duration(const Duration(seconds: 40)), '0 dk');
  });
}
