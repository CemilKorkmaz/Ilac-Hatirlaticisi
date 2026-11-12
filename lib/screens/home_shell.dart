import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../l10n/app_strings.dart';
import 'medications_screen.dart';
import 'settings_screen.dart';
import 'today_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  final CupertinoTabController _tabController = CupertinoTabController();

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final AppColors colors = AppColors.of(context);

    return CupertinoTabScaffold(
      controller: _tabController,
      tabBar: CupertinoTabBar(
        activeColor: colors.accent,
        inactiveColor: colors.tertiaryLabel,
        backgroundColor: colors.isDark
            ? const Color(0xF21C1C1E)
            : const Color(0xF2F9F9F9),
        items: <BottomNavigationBarItem>[
          BottomNavigationBarItem(
            icon: const Icon(CupertinoIcons.time),
            label: l10n.t('tabToday'),
          ),
          BottomNavigationBarItem(
            icon: const Icon(CupertinoIcons.list_bullet),
            label: l10n.t('tabMeds'),
          ),
          BottomNavigationBarItem(
            icon: const Icon(CupertinoIcons.settings),
            label: l10n.t('tabSettings'),
          ),
        ],
      ),
      tabBuilder: (BuildContext context, int index) {
        Widget screen;
        switch (index) {
          case 0:
            screen = const TodayScreen();
            break;
          case 1:
            screen = const MedicationsScreen();
            break;
          default:
            screen = const SettingsScreen();
        }
        return CupertinoTabView(
          builder: (BuildContext context) => screen,
        );
      },
    );
  }
}
