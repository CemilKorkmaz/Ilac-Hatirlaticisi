import 'dart:async';

import 'package:flutter/cupertino.dart';

import '../core/app_theme.dart';

/// Minimal iOS-style toast (Cupertino has no SnackBar).
void showToast(BuildContext context, String message) {
  final OverlayState? overlay = Overlay.maybeOf(context);
  if (overlay == null) return;
  final AppColors colors = AppColors.of(context);
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (BuildContext overlayContext) {
      return Positioned(
        left: 24,
        right: 24,
        bottom: 96,
        child: IgnorePointer(
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              decoration: BoxDecoration(
                color: colors.isDark
                    ? const Color(0xE62C2C2E)
                    : const Color(0xE61C1C1E),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: AppText.subhead.copyWith(
                  color: CupertinoColors.white,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
  overlay.insert(entry);
  Timer(const Duration(milliseconds: 2200), () {
    if (entry.mounted) entry.remove();
  });
}
