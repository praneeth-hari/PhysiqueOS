// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/presentation/widgets/home_appbar.dart';
import 'package:opennutritracker/core/presentation/widgets/main_appbar.dart';
import 'package:opennutritracker/features/diary/diary_page.dart';
import 'package:opennutritracker/features/home/home_page.dart';
import 'package:opennutritracker/features/profile/profile_page.dart';
import 'package:opennutritracker/features/trends/presentation/trends_page.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/physiqueos/features/shell/shell_tab.dart';

/// The tabs of the main screen, in bar order (seam S2).
///
/// M2 returns exactly upstream's four tabs, with the same identifiers, icons,
/// labels and app bars. A module adds its tab here when its feature exists
/// (Gym in M7a, Progress in M8); there are no placeholder tabs.
List<ShellTab> physiqueOSShellTabs(BuildContext context) {
  final l10n = S.of(context);
  return [
    ShellTab(
      id: 'nav-home',
      icon: Icons.home_outlined,
      selectedIcon: Icons.home_rounded,
      label: (context) => S.of(context).homeLabel,
      page: const HomePage(),
      appBar: (context) => const HomeAppbar(),
    ),
    ShellTab(
      id: 'nav-diary',
      icon: Icons.book_outlined,
      selectedIcon: Icons.book_rounded,
      label: (context) => S.of(context).diaryLabel,
      page: const DiaryPage(),
      appBar: (context) =>
          MainAppbar(title: l10n.diaryLabel, iconData: Icons.book),
    ),
    ShellTab(
      id: 'nav-trends',
      icon: Icons.insights_outlined,
      selectedIcon: Icons.insights_rounded,
      label: (context) => S.of(context).trendsLabel,
      page: const TrendsPage(),
      appBar: (context) =>
          MainAppbar(title: l10n.trendsLabel, iconData: Icons.insights),
    ),
    ShellTab(
      id: 'nav-you',
      icon: Icons.account_circle_outlined,
      selectedIcon: Icons.account_circle_rounded,
      label: (context) => S.of(context).youLabel,
      page: const ProfilePage(),
      appBar: (context) =>
          MainAppbar(title: l10n.youLabel, iconData: Icons.account_circle),
    ),
  ];
}
