// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:logging/logging.dart';
import 'package:opennutritracker/core/domain/entity/kcal_goal_breakdown_entity.dart';
import 'package:opennutritracker/core/domain/usecase/get_kcal_goal_breakdown_usecase.dart';
import 'package:opennutritracker/core/presentation/sources_screen.dart';
import 'package:opennutritracker/core/presentation/widgets/app_card.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/calc/macro_calc.dart';
import 'package:opennutritracker/core/utils/energy_display.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_profile.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_service.dart';
import 'package:opennutritracker/physiqueos/features/targets/presentation/target_labels.dart';
import 'package:opennutritracker/physiqueos/features/targets/presentation/targets_screen.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// "How your goal is calculated" (seam S5): explains today's goal from the
/// user's own targets, or shows [upstream] while they have none.
class TargetsGoalInfo extends StatefulWidget {
  /// False where the goal is not the stored one: onboarding explains a goal
  /// that is not saved yet, and it is always upstream's.
  final bool explainsToday;
  final Widget upstream;

  const TargetsGoalInfo({
    super.key,
    required this.explainsToday,
    required this.upstream,
  });

  @override
  State<TargetsGoalInfo> createState() => _TargetsGoalInfoState();
}

typedef _Explanation = ({TodayGoal? goal, KcalGoalBreakdownEntity? breakdown});

class _TargetsGoalInfoState extends State<TargetsGoalInfo> {
  static final _log = Logger('TargetsGoalInfo');

  Future<_Explanation>? _explanation;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  void _refresh() {
    if (widget.explainsToday && locator.isRegistered<TargetService>()) {
      _explanation = _explain();
    }
  }

  Future<void> _openTargets() async {
    await TargetsScreen.open(context);
    if (mounted) setState(_refresh);
  }

  Future<_Explanation> _explain() async {
    try {
      final goal = await locator<TargetService>().explainToday();
      final calculated =
          goal is OwnTargetsGoal && goal.targets.kcal is CalculatedKcal;
      return (
        goal: goal,
        breakdown: calculated
            ? await locator<GetKcalGoalBreakdownUsecase>().getBreakdown()
            : null,
      );
    } on Object catch (e, stack) {
      _log.severe("Could not explain today's goal", e, stack);
      return (goal: null, breakdown: null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final explanation = _explanation;
    if (explanation == null) return widget.upstream;
    return FutureBuilder<_Explanation>(
      future: explanation,
      builder: (context, snapshot) {
        final data = snapshot.data;
        if (data == null) {
          return const Center(child: CircularProgressIndicator());
        }
        return switch (data.goal) {
          null => widget.upstream,
          final OwnTargetsGoal goal => _OwnTargets(
            goal: goal,
            breakdown: data.breakdown,
            onOpenTargets: _openTargets,
          ),
          final KeptGoal goal => _Kept(goal: goal, onOpenTargets: _openTargets),
        };
      },
    );
  }
}

class _OwnTargets extends StatelessWidget {
  final OwnTargetsGoal goal;
  final KcalGoalBreakdownEntity? breakdown;
  final VoidCallback onOpenTargets;

  const _OwnTargets({
    required this.goal,
    required this.breakdown,
    required this.onOpenTargets,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    final s = S.of(context);
    final base = goal.base;
    final burned = goal.burned;
    final breakdown = this.breakdown;
    String energy(double kcal) => EnergyDisplay.formatWithUnit(context, kcal);
    String signed(double kcal) =>
        '${kcal < 0 ? '−' : '+'}${energy(kcal.abs())}';
    Widget macroRow(String label, double grams, double bonus) => _Row(
      label,
      l10n.targetsGoalMacroSum(
        grams.round(),
        // From the rounded ends, so that the sum shown always adds up.
        (grams + bonus).round() - grams.round(),
        (grams + bonus).round(),
      ),
    );

    return _Page(
      onOpenTargets: onOpenTargets,
      children: [
        Text(l10n.targetsGoalIntro),
        _Section(
          title: l10n.targetsGoalStep1,
          children: [
            _Row(l10n.targetsGoalDayType, goal.dayType.dayLabel(l10n)),
            if (breakdown != null) ...[
              _Row(l10n.targetsGoalTdee, energy(breakdown.tdeeKcal)),
              _Row(
                l10n.targetsGoalWeightGoal,
                signed(breakdown.effectiveAdjustmentKcal),
              ),
              _Row(
                l10n.targetsGoalManual,
                signed(breakdown.manualKcalAdjustment),
              ),
            ],
            _Row(
              breakdown == null ? l10n.targetsGoalFixed : l10n.targetsGoalBase,
              energy(base.kcal),
              strong: true,
            ),
          ],
        ),
        _Section(
          title: l10n.targetsGoalStep2,
          children: [
            Text(l10n.targetsGoalActivityHelp),
            _Row(l10n.targetsGoalActivityBurned, signed(burned)),
            _Row(
              l10n.targetsGoalTotal,
              energy(base.kcal + burned),
              strong: true,
            ),
          ],
        ),
        _Section(
          title: l10n.targetsGoalStep3,
          children: [
            Text(switch (goal.targets.macros) {
              PercentMacros() => l10n.targetsGoalMacroPercentHelp,
              GramMacros() => l10n.targetsGoalMacroGramsHelp,
              BodyWeightMacros() => l10n.targetsGoalMacroBodyWeightHelp(
                goal.weightKg.toStringAsFixed(1),
              ),
            }),
            Text(l10n.targetsGoalMacroActivityHelp),
            macroRow(
              l10n.targetsCarbs,
              base.carbs,
              MacroCalc.getTotalCarbsGoal(burned),
            ),
            macroRow(
              l10n.targetsFat,
              base.fat,
              MacroCalc.getTotalFatsGoal(burned),
            ),
            macroRow(
              l10n.targetsProtein,
              base.protein,
              MacroCalc.getTotalProteinsGoal(burned),
            ),
          ],
        ),
        if (breakdown != null)
          Text(
            s.kcalGoalInfoEstimateNote,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(fontStyle: FontStyle.italic),
          ),
      ],
    );
  }
}

class _Kept extends StatelessWidget {
  final KeptGoal goal;
  final VoidCallback onOpenTargets;

  const _Kept({required this.goal, required this.onOpenTargets});

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    final day = goal.day;
    return _Page(
      onOpenTargets: onOpenTargets,
      children: [
        Text(l10n.targetsGoalKeptIntro),
        _Section(
          title: l10n.targetsGoalTotal,
          children: [
            _Row(
              l10n.targetsCalories,
              EnergyDisplay.formatWithUnit(context, day.calorieGoal),
              strong: true,
            ),
            for (final (label, grams) in [
              (l10n.targetsCarbs, day.carbsGoal),
              (l10n.targetsFat, day.fatGoal),
              (l10n.targetsProtein, day.proteinGoal),
            ])
              if (grams != null) _Row(label, l10n.targetsGrams(grams.round())),
          ],
        ),
        Text(l10n.targetsGoalKeptHint),
      ],
    );
  }
}

class _Page extends StatelessWidget {
  final VoidCallback onOpenTargets;
  final List<Widget> children;

  const _Page({required this.onOpenTargets, required this.children});

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(Dimens.spacing16),
    children: [
      for (final child in children) ...[
        child,
        const SizedBox(height: Dimens.spacing12),
      ],
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: Semantics(
          identifier: 'goal-info-open-targets',
          child: TextButton.icon(
            onPressed: onOpenTargets,
            icon: const Icon(Icons.track_changes_rounded, size: 18),
            label: Text(physiqueStringsOf(context).targetsOpen),
          ),
        ),
      ),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: Semantics(
          identifier: 'goal-info-sources',
          child: TextButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const SourcesScreen()),
            ),
            icon: const Icon(Icons.menu_book_rounded, size: 18),
            label: Text(S.of(context).settingsSourcesLabel),
          ),
        ),
      ),
    ],
  );
}

class _Section extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _Section({required this.title, required this.children});

  @override
  Widget build(BuildContext context) => AppCard(
    padding: const EdgeInsets.all(Dimens.spacing16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        for (final child in children) ...[
          const SizedBox(height: Dimens.spacing8),
          child,
        ],
      ],
    ),
  );
}

class _Row extends StatelessWidget {
  final String label;
  final String value;
  final bool strong;

  const _Row(this.label, this.value, {this.strong = false});

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium?.copyWith(
      fontWeight: strong ? FontWeight.w700 : null,
    );
    return Row(
      children: [
        Expanded(child: Text(label, style: style)),
        const SizedBox(width: Dimens.spacing12),
        Expanded(
          child: Text(value, style: style, textAlign: TextAlign.end),
        ),
      ],
    );
  }
}
