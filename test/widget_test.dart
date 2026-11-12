import 'package:flutter/cupertino.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ilac_hatirlaticisi/data/dose_log.dart';
import 'package:ilac_hatirlaticisi/data/medication.dart';
import 'package:ilac_hatirlaticisi/l10n/app_strings.dart';
import 'package:ilac_hatirlaticisi/state/medication_controller.dart';
import 'package:ilac_hatirlaticisi/widgets/dose_tile.dart';

Widget wrap(Widget child) {
  return CupertinoApp(
    locale: const Locale('tr'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
      AppLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
    ],
    home: CupertinoPageScaffold(child: Center(child: child)),
  );
}

TodayDose buildDose({DoseStatus? status}) {
  return TodayDose(
    medication: Medication(
      id: 1,
      name: 'Vitamin D3',
      kind: MedicationKind.vitamin,
      minutes: const <int>[8 * 60],
      dosage: '1 damla',
    ),
    date: DateTime(2026, 11, 12),
    minute: 8 * 60,
    status: status,
  );
}

void main() {
  testWidgets('dose tile renders time, name and dosage', (WidgetTester tester) async {
    await tester.pumpWidget(wrap(DoseTile(dose: buildDose(), use24Hour: true)));
    await tester.pumpAndSettle();

    expect(find.text('08:00'), findsOneWidget);
    expect(find.text('Vitamin D3'), findsOneWidget);
    expect(find.text('1 damla'), findsOneWidget);
    expect(find.byIcon(CupertinoIcons.check_mark), findsNothing);
  });

  testWidgets('taken dose shows a check mark and the status label',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      wrap(DoseTile(dose: buildDose(status: DoseStatus.taken), use24Hour: true)),
    );
    await tester.pumpAndSettle();

    expect(find.byIcon(CupertinoIcons.check_mark), findsOneWidget);
    expect(find.text('Alındı'), findsOneWidget);
  });

  testWidgets('12 hour format is honoured', (WidgetTester tester) async {
    await tester.pumpWidget(wrap(DoseTile(dose: buildDose(), use24Hour: false)));
    await tester.pumpAndSettle();

    expect(find.textContaining('8:00'), findsOneWidget);
  });
}
