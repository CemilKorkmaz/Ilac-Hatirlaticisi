import 'package:flutter/cupertino.dart';

import '../core/app_theme.dart';
import '../core/formatters.dart';
import '../l10n/app_strings.dart';
import '../state/medication_controller.dart';
import 'app_card.dart';
import 'kind_badge.dart';

/// One row of the "Today" list.
class DoseTile extends StatelessWidget {
  const DoseTile({
    super.key,
    required this.dose,
    required this.use24Hour,
    this.onTapCheck,
    this.onLongPress,
  });

  final TodayDose dose;
  final bool use24Hour;
  final VoidCallback? onTapCheck;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final AppColors colors = AppColors.of(context);
    final String time = formatMinuteOfDay(
      dose.minute,
      use24Hour: use24Hour,
      isTurkish: l10n.isTurkish,
    );
    final Duration diff = dose.time.difference(DateTime.now());
    final bool soon =
        dose.isPending && diff.inMinutes <= 30 && diff.inMinutes >= -30;

    final Color nameColor =
        dose.isSkipped ? colors.tertiaryLabel : colors.label;
    final String subtitle = dose.isTaken
        ? l10n.t('doseTaken')
        : dose.isSkipped
            ? l10n.t('doseSkipped')
            : ((dose.medication.dosage ?? '').isEmpty
                ? l10n.t('dosePending')
                : dose.medication.dosage!);

    return GestureDetector(
      onLongPress: onLongPress,
      child: AppCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        radius: 18,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            SizedBox(
              width: 56,
              child: Text(
                time,
                style: AppText.tabular.copyWith(
                  fontSize: 16,
                  color: dose.isPending ? colors.label : colors.secondaryLabel,
                ),
              ),
            ),
            KindBadge(kind: dose.medication.kind, size: 38),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Flexible(
                        child: Text(
                          dose.medication.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.headline.copyWith(
                            fontSize: 16,
                            color: nameColor,
                            decoration: dose.isSkipped
                                ? TextDecoration.lineThrough
                                : TextDecoration.none,
                          ),
                        ),
                      ),
                      if (soon) ...<Widget>[
                        const SizedBox(width: 6),
                        AppChip(
                          label: l10n.t('nextDoseSoon'),
                          color: colors.accent,
                          compact: true,
                        ),
                      ],
                    ],
                  ),
                  if (subtitle.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.footnote.copyWith(
                        color: dose.isTaken
                            ? colors.green
                            : colors.secondaryLabel,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: onTapCheck,
              behavior: HitTestBehavior.opaque,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: dose.isTaken
                      ? colors.green
                      : (dose.isSkipped ? colors.fill : null),
                  border: dose.isPending
                      ? Border.all(color: colors.tertiaryLabel, width: 1.6)
                      : null,
                ),
                child: dose.isTaken
                    ? const Icon(
                        CupertinoIcons.check_mark,
                        size: 17,
                        color: CupertinoColors.white,
                      )
                    : dose.isSkipped
                        ? Icon(
                            CupertinoIcons.xmark,
                            size: 15,
                            color: colors.secondaryLabel,
                          )
                        : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
