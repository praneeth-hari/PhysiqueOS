// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:opennutritracker/core/domain/entity/app_theme_entity.dart';
import 'package:opennutritracker/core/domain/entity/profile_entity.dart';
import 'package:opennutritracker/core/domain/usecase/get_kcal_goal_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_profiles_usecase.dart';
import 'package:opennutritracker/core/presentation/widgets/app_card.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/energy_display.dart';
import 'package:opennutritracker/core/utils/hive_db_provider.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/navigation_options.dart';
import 'package:opennutritracker/core/utils/theme_mode_provider.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:opennutritracker/features/profile/presentation/utils/profile_display_format.dart';
import 'package:opennutritracker/features/profile/presentation/utils/profile_display_name.dart';
import 'package:opennutritracker/features/profile/profile_page.dart';
import 'package:opennutritracker/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/physiqueos/core/presentation/inset_group.dart';
import 'package:opennutritracker/physiqueos/core/presentation/load_or_retry.dart';
import 'package:opennutritracker/physiqueos/core/sound/app_sounds.dart';
import 'package:opennutritracker/physiqueos/core/store/physique_store.dart';
import 'package:opennutritracker/physiqueos/core/theme/physique_theme.dart';
import 'package:opennutritracker/physiqueos/features/music/domain/music_player.dart';
import 'package:opennutritracker/physiqueos/features/plan_import/data/plan_importer.dart';
import 'package:opennutritracker/physiqueos/features/plan_import/presentation/plan_import_screen.dart';
import 'package:opennutritracker/physiqueos/features/steps/data/step_repository.dart';
import 'package:opennutritracker/physiqueos/features/steps/domain/step_service.dart';
import 'package:opennutritracker/physiqueos/features/steps/presentation/count_with_phone.dart';
import 'package:opennutritracker/physiqueos/features/targets/presentation/targets_screen.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/workout_repository.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/plan_week_screen.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/week_screen.dart';
import 'package:opennutritracker/physiqueos/features/you/profile_picture.dart';
import 'package:opennutritracker/physiqueos/features/you/settings_part.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';
import 'package:provider/provider.dart';

/// Whether the You tab is ours (seam S18). Not in upstream's own tests.
bool get isPhysiqueOSYou =>
    locator.isRegistered<PhysiqueStore>() &&
    locator.isRegistered<WorkoutRepository>();

/// Whether the profile draws [state] (seam S18). It shows what it has while it
/// reads again: a spinner would throw the page back to its top.
bool keepsYouWhileLoading(ProfileState previous, ProfileState state) =>
    !isPhysiqueOSYou || state is! ProfileLoadingState;

typedef _You = ({
  ProfileEntity? profile,
  double kcalGoal,
  int? trainingDays,
  bool hasPlanFromPdf,
  bool? countsSteps,
});

/// The You tab: the user, their plans, the switches used most, and the way to
/// every other setting.
class YouPage extends StatefulWidget {
  final ProfileLoadedState state;

  const YouPage(this.state, {super.key});

  @override
  State<YouPage> createState() => _YouPageState();
}

class _YouPageState extends State<YouPage> {
  final _changes = Listenable.merge([
    locator<HiveDBProvider>(),
    locator<PhysiqueStore>().replaced,
    if (locator.isRegistered<StepService>()) locator<StepService>().changed,
  ]);
  bool _busy = false;

  Future<_You> _load() async {
    final plan = await locator<WorkoutRepository>().getPlan();
    final canCount =
        locator.isRegistered<StepService>() &&
        locator<StepService>().phone.isSupported;
    return (
      profile: locator<GetProfilesUsecase>().getActiveProfile(),
      kcalGoal: await locator<GetKcalGoalUsecase>().getKcalGoal(),
      trainingDays: plan?.weekdays.length,
      hasPlanFromPdf: await PlanImporter().hasImported(),
      countsSteps: canCount
          ? await locator<StepRepository>().countsWithPhone()
          : null,
    );
  }

  Future<void> _countSteps(bool on) async {
    if (_busy) return;
    setState(() => _busy = true);
    await setCountsWithPhone(context, on: on, startedOn: ProfileStamp.now());
    if (mounted) setState(() => _busy = false);
  }

  void _setDark(ThemeModeProvider themes, bool on) {
    final theme = on ? AppThemeEntity.dark : AppThemeEntity.system;
    locator<SettingsBloc>()
      ..setAppTheme(theme)
      ..add(LoadSettingsEvent());
    themes.updateTheme(theme);
  }

  @override
  Widget build(BuildContext context) => LoadOrRetry<_You>(
    refreshOn: _changes,
    load: _load,
    builder: (context, you, reload) {
      final l10n = physiqueStringsOf(context);
      final s = S.of(context);
      final switches = _switches(context, l10n, you);
      return ListView(
        padding: const EdgeInsets.only(bottom: Dimens.spacing32),
        children: [
          if (you.profile case final profile?)
            _profile(context, profile, reload),
          InsetGroup(
            children: [
              InsetTile(
                id: 'you-goal',
                icon: Icons.restaurant_rounded,
                color: const Color(0xFF5F9E0F),
                title: l10n.youGoal,
                value:
                    '${NumberFormat.decimalPattern(l10n.localeName).format(EnergyDisplay.displayValue(context, you.kcalGoal))} '
                    '${EnergyDisplay.unitLabel(context)}',
                onTap: () => TargetsScreen.open(context),
              ),
              InsetTile(
                id: 'you-workout-plan',
                icon: Icons.fitness_center_rounded,
                color: PhysiqueOSColors.training,
                title: l10n.youWorkoutPlan,
                value: switch (you.trainingDays) {
                  final days? => l10n.youDays(days),
                  null => l10n.youNoPlan,
                },
                onTap: () => you.trainingDays == null
                    ? PlanWeekScreen.open(context)
                    : WeekScreen.open(context),
              ),
              InsetTile(
                id: 'you-plan-pdf',
                icon: Icons.picture_as_pdf_rounded,
                color: const Color(0xFFD93A4E),
                title: l10n.youPlanPdf,
                value: you.hasPlanFromPdf ? l10n.youAdded : null,
                onTap: () => PlanImportScreen.open(context),
              ),
            ],
          ),
          if (switches.isNotEmpty) InsetGroup(children: switches),
          InsetGroup(
            children: [
              InsetTile(
                id: 'you-recipes',
                icon: Icons.menu_book_rounded,
                color: const Color(0xFFB0620A),
                title: s.recipesLabel,
                onTap: () => Navigator.of(
                  context,
                ).pushNamed(NavigationOptions.recipesRoute),
              ),
              InsetTile(
                id: 'you-fasting',
                icon: Icons.timer_rounded,
                color: const Color(0xFF14808A),
                title: s.profileFastingEntry,
                onTap: () => Navigator.of(
                  context,
                ).pushNamed(NavigationOptions.fastingRoute),
              ),
            ],
          ),
          InsetGroup(
            children: [
              InsetTile(
                id: 'you-units',
                icon: Icons.straighten_rounded,
                color: const Color(0xFF1C76D2),
                title: l10n.youUnits,
                value:
                    '${widget.state.bodyWeightUnit.getLabel(context)}, '
                    '${widget.state.usesImperialFoodUnits ? s.flOzUnit : s.mlLabel}',
                onTap: () =>
                    SettingsPartScreen.open(context, SettingsPart.units),
              ),
              InsetTile(
                id: 'you-backup',
                icon: Icons.lock_rounded,
                color: const Color(0xFF26884B),
                title: l10n.youBackup,
                onTap: () =>
                    SettingsPartScreen.open(context, SettingsPart.backup),
              ),
              InsetTile(
                id: 'you-settings',
                icon: Icons.settings_rounded,
                color: const Color(0xFF6A6D76),
                title: l10n.youAllSettings,
                onTap: () => Navigator.of(
                  context,
                ).pushNamed(NavigationOptions.settingsRoute),
              ),
            ],
          ),
        ],
      );
    },
  );

  List<Widget> _switches(
    BuildContext context,
    PhysiqueStrings l10n,
    _You you,
  ) => [
    if (you.countsSteps case final counts?)
      InsetSwitch(
        id: 'you-steps',
        icon: Icons.directions_walk_rounded,
        color: const Color(0xFFC79200),
        title: l10n.youSteps,
        value: counts,
        onChanged: _busy ? null : _countSteps,
      ),
    if (AppSounds.instance case final sounds? when AppSounds.isSupported)
      ValueListenableBuilder(
        valueListenable: sounds.enabled,
        builder: (_, enabled, _) => InsetSwitch(
          id: 'you-sounds',
          icon: Icons.volume_up_rounded,
          color: PhysiqueOSColors.training,
          title: l10n.youSounds,
          value: enabled,
          onChanged: (on) {
            sounds.setEnabled(on);
            sounds.play(AppSound.setDone);
          },
        ),
      ),
    if (MusicPlayer.instance case final player?)
      ValueListenableBuilder(
        valueListenable: player.showsInWorkout,
        builder: (_, shows, _) => InsetSwitch(
          id: 'you-music',
          icon: Icons.music_note_rounded,
          color: const Color(0xFF7C4DE8),
          title: l10n.youMusic,
          value: shows,
          onChanged: player.setShowsInWorkout,
        ),
      ),
    if (context.watch<ThemeModeProvider?>() case final themes?)
      InsetSwitch(
        id: 'you-dark',
        icon: Icons.dark_mode_rounded,
        color: const Color(0xFF6A6D76),
        title: l10n.youDark,
        value: themes.appTheme == AppThemeEntity.dark,
        onChanged: (on) => _setDark(themes, on),
      ),
  ];

  Widget _profile(
    BuildContext context,
    ProfileEntity profile,
    Future<void> Function() reload,
  ) {
    final l10n = physiqueStringsOf(context);
    final s = S.of(context);
    final theme = Theme.of(context);
    final user = widget.state.userEntity;
    String weight(double kg) => formatBodyWeight(
      kg,
      widget.state.bodyWeightUnit,
      kgLabel: s.kgLabel,
      lbLabel: s.lbsLabel,
      stLabel: s.stLabel,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Dimens.spacing16,
        Dimens.spacing8,
        Dimens.spacing16,
        0,
      ),
      child: AppCard(
        child: Semantics(
          identifier: 'you-profile',
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: Dimens.spacing16,
              vertical: Dimens.spacing8,
            ),
            leading: ProfilePicture(profile, onChanged: reload),
            title: Text(
              profileDisplayName(context, profile),
              style: theme.textTheme.titleLarge,
            ),
            subtitle: Text(
              switch (user.targetWeightKg) {
                final goal? => l10n.youWeightGoal(
                  weight(user.weightKG),
                  weight(goal),
                ),
                null => weight(user.weightKG),
              },
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const AboutYouScreen()),
            ),
          ),
        ),
      ),
    );
  }
}

/// Upstream's profile: every fact about the user, their goals and weight.
class AboutYouScreen extends StatelessWidget {
  const AboutYouScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(physiqueStringsOf(context).youAbout)),
    body: const SafeArea(child: ProfilePage(showsDetails: true)),
  );
}
