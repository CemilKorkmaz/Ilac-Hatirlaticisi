import 'package:flutter/cupertino.dart';

import '../core/app_theme.dart';
import '../data/medication.dart';
import '../l10n/app_strings.dart';
import 'app_card.dart';
import 'kind_badge.dart';

/// Card shown in the "Meds" tab: icon, name, times, frequency and a switch.
class MedicationTile extends StatelessWidget {
  const MedicationTile({
    super.key,
    required this.medication,
    required this.use24Hour,
    required this.onTap,
    required this.onEnabledChanged,
    required this.onDelete,
  });

  final Medication medication;
  final bool use24Hour;
  final VoidCallback onTap;
  final ValueChanged<bool> onEnabledChanged;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final AppColors colors = AppColors.of(context);
    final bool dimmed = !medication.enabled;

    return Dismissible(
      key: ValueKey<int>(medication.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 22),
        decoration: BoxDecoration(
          color: colors.red,
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Icon(
          CupertinoIcons.delete,
          color: CupertinoColors.white,
          size: 24,
        ),
      ),
      confirmDismiss: (DismissDirection direction) =>
          confirmMedicationDelete(context, medication),
      onDismissed: (DismissDirection direction) => onDelete(),
      child: AppCard(
        onTap: onTap,
        padding: const EdgeInsets.fromLTRB(14, 13, 10, 13),
        radius: 20,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Opacity(
                  opacity: dimmed ? 0.45 : 1,
                  child: KindBadge(kind: medication.kind, size: 44),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        medication.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.headline.copyWith(
                          fontSize: 16.5,
                          color: dimmed ? colors.secondaryLabel : colors.label,
                        ),
                      ),
                      if ((medication.dosage ?? '').isNotEmpty) ...<Widget>[
                        const SizedBox(height: 2),
                        Text(
                          medication.dosage!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.footnote
                              .copyWith(color: colors.secondaryLabel),
                        ),
                      ],
                    ],
                  ),
                ),
                CupertinoSwitch(
                  value: medication.enabled,
                  activeColor: colors.green,
                  onChanged: onEnabledChanged,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: <Widget>[
                if (medication.minutes.isEmpty)
                  AppChip(
                    label: l10n.t('noDosesYet'),
                    icon: CupertinoIcons.clock,
                  )
                else
                  ...medication.minutes.map(
                    (int minute) => AppChip(
                      label: formatMinute(
                        minute,
                        use24Hour: use24Hour,
                        isTurkish: l10n.isTurkish,
                      ),
                      icon: CupertinoIcons.clock,
                      color:
                          dimmed ? colors.secondaryLabel : colors.accent,
                    ),
                  ),
                AppChip(
                  label: medication.isDaily
                      ? l10n.t('daily')
                      : l10n.frequencySummary(medication.weekdays),
                  icon: CupertinoIcons.calendar,
                  color: dimmed ? colors.secondaryLabel : colors.purple,
                ),
                if ((medication.notes ?? '').isNotEmpty)
                  AppChip(
                    label: medication.notes!,
                    icon: CupertinoIcons.doc_text,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static String formatMinute(
    int minute, {
    required bool use24Hour,
    required bool isTurkish,
  }) {
    final int hour = (minute ~/ 60) % 24;
    final int min = minute % 60;
    final String mm = min.toString().padLeft(2, '0');
    if (use24Hour) {
      return '${hour.toString().padLeft(2, '0')}:$mm';
    }
    final int hour12 = hour % 12 == 0 ? 12 : hour % 12;
    final String suffix =
        hour < 12 ? (isTurkish ? 'ÖÖ' : 'AM') : (isTurkish ? 'ÖS' : 'PM');
    return '$hour12:$mm $suffix';
  }
}

/// Shared delete confirmation used by the list and the edit screen.
Future<bool> confirmMedicationDelete(
  BuildContext context,
  Medication medication,
) async {
  final AppLocalizations l10n = context.l10n;
  final bool? result = await showCupertinoDialog<bool>(
    context: context,
    builder: (BuildContext dialogContext) {
      return CupertinoAlertDialog(
        title: Text(l10n.t('deleteMedicationTitle')),
        content: Text(l10n.deleteMedicationBody(medication.name)),
        actions: <Widget>[
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.t('cancel')),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.t('delete')),
          ),
        ],
      );
    },
  );
  return result ?? false;
}
