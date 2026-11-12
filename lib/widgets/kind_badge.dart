import 'package:flutter/cupertino.dart';

import '../core/app_theme.dart';
import '../data/medication.dart';

Color kindColor(MedicationKind kind, AppColors colors) {
  switch (kind) {
    case MedicationKind.pill:
      return colors.accent;
    case MedicationKind.syrup:
      return colors.orange;
    case MedicationKind.drops:
      return colors.teal;
    case MedicationKind.injection:
      return colors.pink;
    case MedicationKind.vitamin:
      return colors.green;
    case MedicationKind.other:
      return colors.purple;
  }
}

String kindEmoji(MedicationKind kind) {
  switch (kind) {
    case MedicationKind.pill:
      return '💊';
    case MedicationKind.syrup:
      return '🧴';
    case MedicationKind.drops:
      return '💧';
    case MedicationKind.injection:
      return '💉';
    case MedicationKind.vitamin:
      return '🌿';
    case MedicationKind.other:
      return '📋';
  }
}

String kindLabelKey(MedicationKind kind) {
  switch (kind) {
    case MedicationKind.pill:
      return 'kindPill';
    case MedicationKind.syrup:
      return 'kindSyrup';
    case MedicationKind.drops:
      return 'kindDrops';
    case MedicationKind.injection:
      return 'kindInjection';
    case MedicationKind.vitamin:
      return 'kindVitamin';
    case MedicationKind.other:
      return 'kindOther';
  }
}

/// Rounded, tinted square with the medication type emoji.
class KindBadge extends StatelessWidget {
  const KindBadge({super.key, required this.kind, this.size = 46});

  final MedicationKind kind;
  final double size;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = AppColors.of(context);
    final Color color = kindColor(kind, colors);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withAlpha(colors.isDark ? 56 : 36),
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      alignment: Alignment.center,
      child: Text(
        kindEmoji(kind),
        style: TextStyle(fontSize: size * 0.46),
      ),
    );
  }
}
