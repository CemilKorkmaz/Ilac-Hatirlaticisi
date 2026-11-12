import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../core/formatters.dart';
import '../core/haptics.dart';
import '../data/medication.dart';
import '../l10n/app_strings.dart';
import '../notifications/notification_service.dart';
import '../state/medication_controller.dart';
import '../state/settings_controller.dart';
import '../widgets/app_card.dart';
import '../widgets/kind_badge.dart';
import '../widgets/medication_tile.dart' show confirmMedicationDelete;
import '../widgets/time_picker_sheet.dart';
import '../widgets/weekday_selector.dart';

Future<void> openMedicationForm(
  BuildContext context, {
  Medication? medication,
}) {
  return Navigator.of(context).push<void>(
    CupertinoPageRoute<void>(
      builder: (BuildContext context) =>
          MedicationFormScreen(medication: medication),
    ),
  );
}

class MedicationFormScreen extends StatefulWidget {
  const MedicationFormScreen({super.key, this.medication});

  final Medication? medication;

  @override
  State<MedicationFormScreen> createState() => _MedicationFormScreenState();
}

class _MedicationFormScreenState extends State<MedicationFormScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _dosageController;
  late final TextEditingController _notesController;

  late MedicationKind _kind;
  late List<int> _minutes;
  late Set<int> _weekdays;
  late bool _daily;
  late bool _enabled;

  String? _nameError;
  String? _timeError;
  String? _weekdayError;
  bool _saving = false;

  bool get _isEditing => widget.medication != null;

  @override
  void initState() {
    super.initState();
    final Medication? medication = widget.medication;
    _nameController = TextEditingController(text: medication?.name ?? '');
    _dosageController = TextEditingController(text: medication?.dosage ?? '');
    _notesController = TextEditingController(text: medication?.notes ?? '');
    _kind = medication?.kind ?? MedicationKind.pill;
    _minutes = List<int>.of(
      medication?.minutes ?? <int>[_suggestedMinute()],
    )..sort();
    _weekdays = Set<int>.of(medication?.weekdays ?? <int>{});
    _daily = medication == null ? true : medication.isDaily;
    _enabled = medication?.enabled ?? true;
  }

  int _suggestedMinute() {
    final DateTime now = DateTime.now();
    return ((now.hour + 1) % 24) * 60;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _dosageController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _addTime() async {
    final int base = _minutes.isEmpty ? 8 * 60 : _minutes.last;
    final int suggested = (base + 60) % (24 * 60);
    await _pickTime(initial: suggested, index: null);
  }

  Future<void> _editTime(int index) async {
    await _pickTime(initial: _minutes[index], index: index);
  }

  Future<void> _pickTime({required int initial, int? index}) async {
    final bool use24Hour = context.read<SettingsController>().use24Hour;
    final String doneLabel = context.l10n.t('done');
    final int? picked = await showMinutePicker(
      context: context,
      initialMinute: initial,
      use24Hour: use24Hour,
      doneLabel: doneLabel,
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (index != null) {
        _minutes[index] = picked;
      } else if (!_minutes.contains(picked)) {
        _minutes.add(picked);
      }
      _minutes.sort();
      _timeError = null;
    });
  }

  Future<void> _save() async {
    final AppLocalizations l10n = context.l10n;
    final String name = _nameController.text.trim();
    final bool missingName = name.isEmpty;
    final bool missingTime = _minutes.isEmpty;
    final bool missingWeekday = !_daily && _weekdays.isEmpty;

    if (missingName || missingTime || missingWeekday) {
      setState(() {
        _nameError = missingName ? l10n.t('errorName') : null;
        _timeError = missingTime ? l10n.t('errorTime') : null;
        _weekdayError = missingWeekday ? l10n.t('errorWeekdays') : null;
      });
      await Haptics.light();
      return;
    }

    setState(() => _saving = true);

    final MedicationController controller =
        context.read<MedicationController>();
    final SettingsController settings = context.read<SettingsController>();
    final NotificationService notifications =
        context.read<NotificationService>();

    final String dosage = _dosageController.text.trim();
    final String notes = _notesController.text.trim();

    final Medication medication = Medication(
      id: widget.medication?.id ?? controller.nextId(),
      name: name,
      kind: _kind,
      minutes: List<int>.of(_minutes),
      weekdays: _daily ? <int>{} : Set<int>.of(_weekdays),
      dosage: dosage.isEmpty ? null : dosage,
      notes: notes.isEmpty ? null : notes,
      enabled: _enabled,
      createdAt: widget.medication?.createdAt,
    );

    await controller.save(medication);

    if (!settings.notificationsRequested) {
      final bool granted = await notifications.requestPermissions();
      await settings.setNotificationPermission(
        requested: true,
        granted: granted,
      );
      if (!granted && mounted) {
        await showCupertinoDialog<void>(
          context: context,
          builder: (BuildContext dialogContext) {
            return CupertinoAlertDialog(
              title: Text(l10n.t('notificationsDialogTitle')),
              content: Text(l10n.t('notificationsDialogBody')),
              actions: <Widget>[
                CupertinoDialogAction(
                  isDefaultAction: true,
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: Text(l10n.t('close')),
                ),
              ],
            );
          },
        );
      }
    }

    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final Medication? medication = widget.medication;
    if (medication == null) return;
    final bool confirmed = await confirmMedicationDelete(context, medication);
    if (!confirmed || !mounted) return;
    await context.read<MedicationController>().delete(medication.id);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final AppColors colors = AppColors.of(context);
    final SettingsController settings = context.watch<SettingsController>();

    // Extra room under the last card: the notes field used to sit half hidden
    // at the bottom of the screen, and the keyboard would cover it entirely.
    final MediaQueryData media = MediaQuery.of(context);
    final double listBottomPadding =
        64 + media.viewInsets.bottom + media.viewPadding.bottom;

    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: Text(
          _isEditing ? l10n.t('editMedication') : l10n.t('addMedication'),
        ),
        leading: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: Text(
            l10n.t('cancel'),
            style: AppText.body.copyWith(color: colors.accent, fontSize: 16),
          ),
        ),
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: _saving ? null : _save,
          child: _saving
              ? const CupertinoActivityIndicator(radius: 8)
              : Text(
                  l10n.t('save'),
                  style: AppText.headline.copyWith(
                    color: colors.accent,
                    fontSize: 16,
                  ),
                ),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(16, 18, 16, listBottomPadding),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: <Widget>[
            SectionHeader(l10n.t('typeLabel')),
            _KindSelector(
              value: _kind,
              onChanged: (MedicationKind kind) => setState(() => _kind = kind),
            ),
            SectionHeader(l10n.t('nameLabel')),
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  _FieldBlock(
                    label: l10n.t('nameLabel'),
                    controller: _nameController,
                    placeholder: l10n.t('namePlaceholder'),
                    autofocus: !_isEditing,
                    onChanged: (String value) {
                      if (_nameError != null) {
                        setState(() => _nameError = null);
                      }
                    },
                  ),
                  Container(height: 1, color: colors.separator),
                  _FieldBlock(
                    label: l10n.t('dosageLabel'),
                    controller: _dosageController,
                    placeholder: l10n.t('dosagePlaceholder'),
                  ),
                ],
              ),
            ),
            if (_nameError != null) _ErrorText(_nameError!),
            SectionHeader(l10n.t('timesLabel')),
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
              child: Column(
                children: <Widget>[
                  for (int i = 0; i < _minutes.length; i++)
                    _TimeRow(
                      time: formatMinuteOfDay(
                        _minutes[i],
                        use24Hour: settings.use24Hour,
                        isTurkish: l10n.isTurkish,
                      ),
                      onTap: () => _editTime(i),
                      onRemove: () {
                        setState(() {
                          _minutes.removeAt(i);
                          if (_minutes.isEmpty) _timeError = null;
                        });
                      },
                    ),
                  _AddTimeRow(
                    label: l10n.t('addTime'),
                    onTap: _addTime,
                  ),
                ],
              ),
            ),
            if (_timeError != null) _ErrorText(_timeError!),
            SectionHeader(l10n.t('frequencyLabel')),
            AppCard(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  CupertinoSegmentedControl<int>(
                    groupValue: _daily ? 0 : 1,
                    onValueChanged: (int value) {
                      setState(() {
                        _daily = value == 0;
                        _weekdayError = null;
                      });
                    },
                    children: <int, Widget>{
                      0: Text(
                        l10n.t('daily'),
                        style: AppText.subhead.copyWith(fontSize: 13.5),
                      ),
                      1: Text(
                        l10n.t('specificDays'),
                        style: AppText.subhead.copyWith(fontSize: 13.5),
                      ),
                    },
                  ),
                  if (!_daily) ...<Widget>[
                    const SizedBox(height: 16),
                    WeekdaySelector(
                      selected: _weekdays,
                      onChanged: (Set<int> days) => setState(() {
                        _weekdays = days;
                        _weekdayError = null;
                      }),
                    ),
                    if (_weekdayError != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: _ErrorText(_weekdayError!),
                      ),
                  ],
                ],
              ),
            ),
            SectionHeader(l10n.t('settingsNotifications')),
            AppCard(
              padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          _enabled
                              ? l10n.t('reminderOn')
                              : l10n.t('reminderOff'),
                          style: AppText.body.copyWith(color: colors.label),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n.frequencySummary(
                            _daily ? <int>{} : _weekdays,
                          ),
                          style: AppText.footnote
                              .copyWith(color: colors.secondaryLabel),
                        ),
                      ],
                    ),
                  ),
                  CupertinoSwitch(
                    value: _enabled,
                    activeTrackColor: colors.green,
                    onChanged: (bool value) =>
                        setState(() => _enabled = value),
                  ),
                ],
              ),
            ),
            SectionHeader(l10n.t('notesLabel')),
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: _FieldBlock(
                label: l10n.t('notesLabel'),
                controller: _notesController,
                placeholder: l10n.t('notesPlaceholder'),
                maxLines: 4,
                minLines: 2,
              ),
            ),
            if (_isEditing) ...<Widget>[
              const SizedBox(height: 26),
              CupertinoButton(
                padding: const EdgeInsets.symmetric(vertical: 12),
                onPressed: _saving ? null : _delete,
                child: Text(
                  l10n.t('delete'),
                  style: AppText.body.copyWith(color: colors.red),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ErrorText extends StatelessWidget {
  const _ErrorText(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
      child: Text(
        message,
        style: AppText.footnote.copyWith(color: colors.red),
      ),
    );
  }
}

class _FieldBlock extends StatelessWidget {
  const _FieldBlock({
    required this.label,
    required this.controller,
    required this.placeholder,
    this.autofocus = false,
    this.maxLines = 1,
    this.minLines = 1,
    this.onChanged,
  });

  final String label;
  final TextEditingController controller;
  final String placeholder;
  final bool autofocus;
  final int maxLines;
  final int minLines;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = AppColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: AppText.caption.copyWith(
            color: colors.secondaryLabel,
            fontSize: 12.5,
          ),
        ),
        CupertinoTextField(
          controller: controller,
          placeholder: placeholder,
          autofocus: autofocus,
          maxLines: maxLines,
          minLines: minLines,
          padding: const EdgeInsets.symmetric(vertical: 7),
          cursorColor: colors.accent,
          style: AppText.body.copyWith(color: colors.label, fontSize: 16.5),
          placeholderStyle:
              AppText.body.copyWith(color: colors.tertiaryLabel, fontSize: 16.5),
          onChanged: onChanged,
        ),
      ],
    );
  }
}

class _KindSelector extends StatelessWidget {
  const _KindSelector({required this.value, required this.onChanged});

  final MedicationKind value;
  final ValueChanged<MedicationKind> onChanged;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final AppColors colors = AppColors.of(context);
    return SizedBox(
      height: 84,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 2),
        itemCount: MedicationKind.values.length,
        separatorBuilder: (BuildContext context, int index) =>
            const SizedBox(width: 8),
        itemBuilder: (BuildContext context, int index) {
          final MedicationKind kind = MedicationKind.values[index];
          final bool selected = kind == value;
          final Color color = kindColor(kind, colors);
          return GestureDetector(
            onTap: () {
              Haptics.select();
              onChanged(kind);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 84,
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: selected ? color.withAlpha(colors.isDark ? 56 : 26) : colors.card,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: selected ? color : colors.separator,
                  width: selected ? 1.6 : 1,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Text(
                    kindEmoji(kind),
                    style: const TextStyle(fontSize: 24),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    l10n.t(kindLabelKey(kind)),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.caption.copyWith(
                      fontSize: 11,
                      color: selected ? color : colors.secondaryLabel,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _TimeRow extends StatelessWidget {
  const _TimeRow({
    required this.time,
    required this.onTap,
    required this.onRemove,
  });

  final String time;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = AppColors.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 4, 4, 4),
        child: Row(
          children: <Widget>[
            Icon(CupertinoIcons.clock, size: 19, color: colors.accent),
            const SizedBox(width: 10),
            Text(
              time,
              style: AppText.tabular.copyWith(
                fontSize: 17,
                color: colors.label,
              ),
            ),
            const Spacer(),
            CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: onRemove,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Icon(
                  CupertinoIcons.minus_circle,
                  size: 20,
                  color: colors.red,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddTimeRow extends StatelessWidget {
  const _AddTimeRow({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = AppColors.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
        child: Row(
          children: <Widget>[
            Icon(CupertinoIcons.add_circled, size: 19, color: colors.accent),
            const SizedBox(width: 10),
            Text(
              label,
              style: AppText.body.copyWith(
                color: colors.accent,
                fontSize: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
