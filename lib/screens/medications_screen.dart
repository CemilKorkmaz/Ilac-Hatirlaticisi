import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../core/haptics.dart';
import '../l10n/app_strings.dart';
import '../data/medication.dart';
import '../state/medication_controller.dart';
import '../state/settings_controller.dart';
import '../widgets/empty_state.dart';
import '../widgets/medication_tile.dart';
import '../widgets/toast.dart';
import 'medication_form_screen.dart';

class MedicationsScreen extends StatelessWidget {
  const MedicationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final AppColors colors = AppColors.of(context);
    final MedicationController controller = context.watch<MedicationController>();
    final SettingsController settings = context.watch<SettingsController>();
    final List<Medication> medications = controller.medications;

    return CupertinoPageScaffold(
      child: CustomScrollView(
        slivers: <Widget>[
          CupertinoSliverNavigationBar(
            largeTitle: Text(l10n.t('myMeds')),
            trailing: CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: () {
                Haptics.select();
                openMedicationForm(context);
              },
              child: Icon(CupertinoIcons.add, size: 25, color: colors.accent),
            ),
          ),
          if (medications.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: EmptyState(
                  icon: CupertinoIcons.bell,
                  title: l10n.t('noMedsTitle'),
                  body: l10n.t('noMedsBody'),
                  actionLabel: l10n.t('noMedsCta'),
                  onAction: () => openMedicationForm(context),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (BuildContext context, int index) {
                    final Medication medication = medications[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: MedicationTile(
                        medication: medication,
                        use24Hour: settings.use24Hour,
                        onTap: () =>
                            openMedicationForm(context, medication: medication),
                        onEnabledChanged: (bool value) async {
                          await Haptics.select();
                          await controller.setEnabled(medication.id, value);
                        },
                        onDelete: () async {
                          await Haptics.medium();
                          await controller.delete(medication.id);
                          if (!context.mounted) return;
                          showToast(
                            context,
                            AppLocalizations.of(context).t('deletedMedication'),
                          );
                        },
                      ),
                    );
                  },
                  childCount: medications.length,
                ),
              ),
            ),
          if (medications.isNotEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 30),
                child: Text(
                  l10n.t('swipeHint'),
                  textAlign: TextAlign.center,
                  style: AppText.footnote.copyWith(color: colors.tertiaryLabel),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
