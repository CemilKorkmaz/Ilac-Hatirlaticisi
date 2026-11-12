import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../core/formatters.dart';
import '../core/haptics.dart';
import '../data/dose_log.dart';
import '../l10n/app_strings.dart';
import '../state/medication_controller.dart';
import '../notifications/notification_service.dart';
import '../state/settings_controller.dart';
import '../widgets/app_card.dart';
import '../widgets/dose_tile.dart';
import '../widgets/empty_state.dart';
import '../widgets/progress_ring.dart';
import 'medication_form_screen.dart';

class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key});

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // Refreshes the countdown / "now" badge while the screen is open.
    _timer = Timer.periodic(const Duration(seconds: 30), (Timer timer) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final AppColors colors = AppColors.of(context);
    final MedicationController controller = context.watch<MedicationController>();
    final SettingsController settings = context.watch<SettingsController>();

    final DateTime now = DateTime.now();
    final List<TodayDose> doses = controller.dosesFor(now);
    final int taken = doses.where((TodayDose d) => d.isTaken).length;
    final TodayDose? nextDose = controller.nextDose(now);

    return CupertinoPageScaffold(
      child: CustomScrollView(
        slivers: <Widget>[
          CupertinoSliverNavigationBar(
            largeTitle: Text(l10n.t('today')),
            trailing: CupertinoButton(
              padding: EdgeInsets.zero,
              minSize: 0,
              onPressed: () => openMedicationForm(context),
              child: Icon(CupertinoIcons.add, size: 25, color: colors.accent),
            ),
          ),
          if (!controller.hasMedications)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: EmptyState(
                  icon: CupertinoIcons.time,
                  title: l10n.t('noMedsTitle'),
                  body: l10n.t('noMedsBody'),
                  actionLabel: l10n.t('noMedsCta'),
                  onAction: () => openMedicationForm(context),
                ),
              ),
            )
          else ...<Widget>[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      l10n.t(greetingKey(now)),
                      style: AppText.title2.copyWith(color: colors.label),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.fullDate(now),
                      style: AppText.footnote.copyWith(
                        color: colors.secondaryLabel,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: _NotificationsBanner(),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: _ProgressCard(
                  taken: taken,
                  total: doses.length,
                ),
              ),
            ),
            if (nextDose != null)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: _NextDoseCard(
                    dose: nextDose,
                    use24Hour: settings.use24Hour,
                    onTake: () async {
                      await Haptics.success();
                      await controller.markDose(nextDose, DoseStatus.taken);
                    },
                  ),
                ),
              ),
            if (doses.isEmpty)
              SliverToBoxAdapter(
                child: EmptyState(
                  icon: CupertinoIcons.time,
                  title: l10n.t('noDosesTitle'),
                  body: l10n.t('noDosesBody'),
                  actionLabel: l10n.t('noDosesCta'),
                  onAction: () => openMedicationForm(context),
                ),
              )
            else ...<Widget>[
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
                  child: SectionHeader(l10n.t('dosesHeader')),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (BuildContext context, int index) {
                      final TodayDose dose = doses[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: DoseTile(
                          dose: dose,
                          use24Hour: settings.use24Hour,
                          onTapCheck: () async {
                            await Haptics.select();
                            await controller.markDose(
                              dose,
                              dose.isTaken ? null : DoseStatus.taken,
                            );
                          },
                          onLongPress: () => _showDoseActions(context, dose),
                        ),
                      );
                    },
                    childCount: doses.length,
                  ),
                ),
              ),
            ],
            const SliverToBoxAdapter(child: SizedBox(height: 40)),
          ],
        ],
      ),
    );
  }

  Future<void> _showDoseActions(BuildContext context, TodayDose dose) async {
    final AppLocalizations l10n = context.l10n;
    final MedicationController controller = context.read<MedicationController>();
    final String? result = await showCupertinoModalPopup<String>(
      context: context,
      builder: (BuildContext sheetContext) {
        return CupertinoActionSheet(
          title: Text(dose.medication.name),
          message: Text(
            l10n.fullDate(dose.date),
            style: const TextStyle(fontSize: 13),
          ),
          actions: <Widget>[
            CupertinoActionSheetAction(
              onPressed: () => Navigator.of(sheetContext).pop('taken'),
              child: Text(l10n.t('doseTaken')),
            ),
            CupertinoActionSheetAction(
              onPressed: () => Navigator.of(sheetContext).pop('skipped'),
              isDestructiveAction: true,
              child: Text(l10n.t('skipIt')),
            ),
            CupertinoActionSheetAction(
              onPressed: () => Navigator.of(sheetContext).pop('clear'),
              child: Text(l10n.t('undo')),
            ),
          ],
          cancelButton: CupertinoActionSheetAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(sheetContext).pop(),
            child: Text(l10n.t('close')),
          ),
        );
      },
    );
    if (result == null) return;
    switch (result) {
      case 'taken':
        await controller.markDose(dose, DoseStatus.taken);
        break;
      case 'skipped':
        await controller.markDose(dose, DoseStatus.skipped);
        break;
      case 'clear':
        await controller.markDose(dose, null);
        break;
    }
    await Haptics.light();
  }
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({
    required this.taken,
    required this.total,
  });

  final int taken;
  final int total;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final AppColors colors = AppColors.of(context);
    final double ratio = total == 0 ? 0 : taken / total;
    final bool complete = total > 0 && taken == total;

    return AppCard(
      padding: const EdgeInsets.all(18),
      radius: 22,
      child: Row(
        children: <Widget>[
          ProgressRing(
            value: ratio,
            color: complete ? colors.green : colors.accent,
            trackColor: colors.fill,
            child: Text(
              '$taken',
              style: AppText.title2.copyWith(
                color: complete ? colors.green : colors.label,
                fontSize: 20,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  complete
                      ? l10n.t('allDoneTitle')
                      : l10n.takenOf(taken, total),
                  style: AppText.headline.copyWith(color: colors.label),
                ),
                const SizedBox(height: 4),
                Text(
                  complete
                      ? l10n.t('allDoneBody')
                      : (total == 0
                          ? l10n.t('todayDosesEmptyShort')
                          : l10n.remaining(total - taken)),
                  style: AppText.subhead.copyWith(color: colors.secondaryLabel),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NextDoseCard extends StatelessWidget {
  const _NextDoseCard({
    required this.dose,
    required this.use24Hour,
    required this.onTake,
  });

  final TodayDose dose;
  final bool use24Hour;
  final Future<void> Function() onTake;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final AppColors colors = AppColors.of(context);
    final String time = formatMinuteOfDay(
      dose.minute,
      use24Hour: use24Hour,
      isTurkish: l10n.isTurkish,
    );
    final Duration until = dose.time.difference(DateTime.now());
    final String when = until.inMinutes <= 0
        ? l10n.t('nextDoseSoon')
        : l10n.inDuration(l10n.duration(until));

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors.accentGradient,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: colors.accent.withAlpha(60),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  l10n.t('nextDose').toUpperCase(),
                  style: AppText.caption.copyWith(
                    color: const Color(0xCCFFFFFF),
                    letterSpacing: 0.6,
                    fontSize: 11.5,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  dose.medication.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.title2.copyWith(color: CupertinoColors.white),
                ),
                const SizedBox(height: 3),
                Text(
                  '$time · $when',
                  style: AppText.subhead.copyWith(
                    color: const Color(0xE6FFFFFF),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          CupertinoButton(
            padding: EdgeInsets.zero,
            minSize: 0,
            onPressed: () async {
              await Haptics.success();
              await onTake();
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              decoration: BoxDecoration(
                color: const Color(0x33FFFFFF),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0x4DFFFFFF)),
              ),
              child: Text(
                l10n.t('takeIt'),
                style: AppText.headline.copyWith(
                  color: CupertinoColors.white,
                  fontSize: 15,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Shown only when the user declined notifications, with a shortcut to ask
/// again.
class _NotificationsBanner extends StatelessWidget {
  const _NotificationsBanner();

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final AppColors colors = AppColors.of(context);
    final SettingsController settings = context.watch<SettingsController>();
    if (!settings.notificationsRequested || settings.notificationsGranted) {
      return const SizedBox.shrink();
    }
    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
      radius: 18,
      child: Row(
        children: <Widget>[
          Icon(CupertinoIcons.bell, size: 20, color: colors.orange),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  l10n.t('notificationsOffTitle'),
                  style: AppText.subhead.copyWith(
                    color: colors.label,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  l10n.t('notificationsOffBody'),
                  style: AppText.footnote.copyWith(color: colors.secondaryLabel),
                ),
              ],
            ),
          ),
          CupertinoButton(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            minSize: 0,
            onPressed: () async {
              final NotificationService notifications =
                  context.read<NotificationService>();
              final bool granted = await notifications.requestPermissions();
              await settings.setNotificationPermission(
                requested: true,
                granted: granted,
              );
            },
            child: Text(
              l10n.t('enableAction'),
              style: AppText.headline.copyWith(
                color: colors.accent,
                fontSize: 15,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
