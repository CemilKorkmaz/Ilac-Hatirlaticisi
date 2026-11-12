import 'package:flutter/cupertino.dart';

import '../core/app_theme.dart';
import '../core/haptics.dart';
import '../l10n/app_strings.dart';

/// iOS-style row of seven circular day toggles.
class WeekdaySelector extends StatelessWidget {
  const WeekdaySelector({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final Set<int> selected;
  final ValueChanged<Set<int>> onChanged;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = AppColors.of(context);
    final AppLocalizations l10n = context.l10n;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List<Widget>.generate(7, (int index) {
        final int weekday = index + 1;
        final bool isSelected = selected.contains(weekday);
        return GestureDetector(
          onTap: () {
            Haptics.select();
            final Set<int> next = Set<int>.of(selected);
            if (isSelected) {
              next.remove(weekday);
            } else {
              next.add(weekday);
            }
            onChanged(next);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isSelected ? colors.accent : colors.fill,
              shape: BoxShape.circle,
            ),
            child: Text(
              l10n.weekdaysShort[index],
              style: AppText.caption.copyWith(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isSelected ? CupertinoColors.white : colors.label,
              ),
            ),
          ),
        );
      }),
    );
  }
}
