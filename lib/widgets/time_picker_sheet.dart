import 'package:flutter/cupertino.dart';

import '../core/app_theme.dart';

/// Bottom sheet with a native iOS time wheel.
/// Returns the picked time as minutes since midnight.
Future<int?> showMinutePicker({
  required BuildContext context,
  required int initialMinute,
  required bool use24Hour,
  required String doneLabel,
}) {
  int current = initialMinute;
  if (current < 0) current = 0;
  if (current > 1439) current = 1439;
  return showCupertinoModalPopup<int>(
    context: context,
    builder: (BuildContext sheetContext) {
      final AppColors colors = AppColors.of(sheetContext);
      return Container(
        height: 306,
        decoration: BoxDecoration(
          color: colors.elevated,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            children: <Widget>[
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: <Widget>[
                  CupertinoButton(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    onPressed: () => Navigator.of(sheetContext).pop(current),
                    child: Text(
                      doneLabel,
                      style: AppText.headline.copyWith(color: colors.accent),
                    ),
                  ),
                ],
              ),
              Expanded(
                child: CupertinoDatePicker(
                  mode: CupertinoDatePickerMode.time,
                  use24hFormat: use24Hour,
                  initialDateTime:
                      DateTime(2020, 1, 1, current ~/ 60, current % 60),
                  minuteInterval: 1,
                  onDateTimeChanged: (DateTime date) {
                    current = date.hour * 60 + date.minute;
                  },
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
