// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/presentation/widgets/home_appbar.dart';
import 'package:opennutritracker/core/presentation/widgets/main_appbar.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/features/diary/diary_page.dart';
import 'package:opennutritracker/features/home/home_page.dart';
import 'package:opennutritracker/features/profile/profile_page.dart';
import 'package:opennutritracker/features/trends/presentation/trends_page.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/physiqueos/core/theme/physique_look.dart';
import 'package:opennutritracker/physiqueos/core/theme/physique_theme.dart';
import 'package:opennutritracker/physiqueos/features/diary/presentation/scan_button.dart';
import 'package:opennutritracker/physiqueos/features/shell/shell_tab.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/workout_repository.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/gym_page.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// The tabs of the main screen, in bar order (seam S2).
///
/// Upstream's four tabs, with the same identifiers, icons, labels and app bars,
/// and Gym in the middle (M7a). Only upstream's where PhysiqueOS is not
/// registered (upstream's own tests).
List<ShellTab> physiqueOSShellTabs(BuildContext context) {
  final l10n = S.of(context);
  return [
    ShellTab(
      id: 'nav-home',
      icon: Icons.home_outlined,
      selectedIcon: Icons.home_rounded,
      label: (context) => locator.isRegistered<WorkoutRepository>()
          ? physiqueStringsOf(context).weekToday
          : S.of(context).homeLabel,
      page: const HomePage(),
      appBar: (context) => const HomeAppbar(),
    ),
    ShellTab(
      id: 'nav-diary',
      icon: Icons.book_outlined,
      selectedIcon: Icons.book_rounded,
      label: (context) => physiqueStringsOf(context).mealsTab,
      page: const DiaryPage(),
      appBar: (context) => MainAppbar(
        title: physiqueStringsOf(context).mealsTab,
        iconData: Icons.book,
      ),
      action: (_) => const ScanButton(),
    ),
    if (locator.isRegistered<WorkoutRepository>())
      ShellTab(
        id: 'nav-gym',
        icon: Icons.fitness_center_outlined,
        selectedIcon: Icons.fitness_center_rounded,
        label: (context) => physiqueStringsOf(context).gymTab,
        color: PhysiqueOSColors.training,
        page: const SectionTheme.training(child: GymPage()),
        appBar: (context) => MainAppbar(
          title: physiqueStringsOf(context).gymTab,
          iconData: Icons.fitness_center,
        ),
      ),
    ShellTab(
      id: 'nav-trends',
      icon: Icons.insights_outlined,
      selectedIcon: Icons.insights_rounded,
      label: (context) => physiqueStringsOf(context).progress,
      color: PhysiqueOSColors.progress,
      page: const TrendsPage(),
      appBar: (context) => MainAppbar(
        title: physiqueStringsOf(context).progress,
        iconData: Icons.insights,
      ),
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
