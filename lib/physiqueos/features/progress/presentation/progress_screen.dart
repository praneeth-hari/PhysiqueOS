// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/presentation/widgets/app_card.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/energy_display.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/physiqueos/core/presentation/load_or_retry.dart';
import 'package:opennutritracker/physiqueos/features/photos/data/photo_repository.dart';
import 'package:opennutritracker/physiqueos/features/photos/presentation/photos_screen.dart';
import 'package:opennutritracker/physiqueos/features/progress/domain/progress_report.dart';
import 'package:opennutritracker/physiqueos/features/progress/domain/progress_service.dart';
import 'package:opennutritracker/physiqueos/features/recap/domain/recap_service.dart';
import 'package:opennutritracker/physiqueos/features/recap/presentation/recap_card.dart';
import 'package:opennutritracker/physiqueos/features/steps/presentation/step_labels.dart';
import 'package:opennutritracker/physiqueos/features/targets/presentation/target_labels.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/workout_labels.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// Food, weight, workouts and steps of the last days, next to the days before.
class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});

  static Future<void> open(BuildContext context) => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => const ProgressScreen()));

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  int _days = 7;

  Future<({Progress progress, LiftUnit unit})> _load() async => (
    progress: await locator<ProgressService>().lastDays(_days),
    unit: LiftUnit.of(await locator<GetConfigUsecase>().getConfig()),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.progress)),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(Dimens.spacing8),
              child: Wrap(
                spacing: Dimens.spacing8,
                children: [
                  for (final days in const [7, 30, 90])
                    Semantics(
                      identifier: 'progress-days-$days',
                      child: ChoiceChip(
                        label: Text(l10n.progressDays(days)),
                        selected: days == _days,
                        onSelected: (_) => setState(() => _days = days),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: LoadOrRetry(
                key: ValueKey(_days),
                load: _load,
                builder: (context, data, _) => _Report(
                  data.progress.report,
                  data.progress.before,
                  data.unit,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Report extends StatelessWidget {
  final ProgressReport report;
  final ProgressReport before;
  final LiftUnit unit;

  const _Report(this.report, this.before, this.unit);

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    final date = DateFormat.MMMd(
      Localizations.localeOf(context).toLanguageTag(),
    );
    String energy(double kcal) => EnergyDisplay.formatWithUnit(context, kcal);
    String grams(({double eaten, double goal}) macro) =>
        l10n.progressEatenOfGoal(
          '${macro.eaten.round()} g',
          '${macro.goal.round()} g',
        );
    final food = report.food;
    final weight = report.weightKg;
    final steps = report.averageSteps;

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: Dimens.spacing16),
      children: [
        if (locator.isRegistered<RecapService>())
          Padding(
            padding: const EdgeInsets.only(bottom: Dimens.spacing16),
            child: RecapTile(
              id: 'progress-recap',
              title: l10n.recap,
              subtitle: l10n.recapHint,
            ),
          ),
        if (locator.isRegistered<PhotoRepository>())
          Padding(
            padding: const EdgeInsets.only(bottom: Dimens.spacing16),
            child: AppCard(
              child: Semantics(
                identifier: 'progress-photos',
                child: ListTile(
                  leading: const Icon(Icons.photo_library_rounded),
                  title: Text(l10n.photos),
                  subtitle: Text(l10n.photosHelp),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => PhotosScreen.open(context),
                ),
              ),
            ),
          ),
        Text(
          l10n.progressRange(
            date.format(report.first),
            date.format(report.last),
          ),
          style: Theme.of(context).textTheme.bodySmall,
        ),
        if (report.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: Dimens.spacing24),
            child: Text(l10n.progressNothing, textAlign: TextAlign.center),
          ),
        if (food != null)
          _Section('progress-food', l10n.progressFood, [
            _Line(l10n.progressLogged(food.days, report.length), ''),
            _Line(
              l10n.progressAverage,
              energy(food.kcal),
              before: switch (before.food) {
                final food? => energy(food.kcal),
                null => null,
              },
            ),
            _Line(l10n.progressGoal, energy(food.kcalGoal)),
            _Line(
              l10n.progressOnTarget,
              l10n.progressOf(food.onTarget, food.days),
            ),
            if (food.protein case final protein?)
              _Line(l10n.progressProtein, grams(protein)),
            if (food.carbs case final carbs?)
              _Line(l10n.progressCarbs, grams(carbs)),
            if (food.fat case final fat?) _Line(l10n.progressFat, grams(fat)),
          ]),
        if (report.foodByType.isNotEmpty)
          _Section('progress-day-types', l10n.progressDayTypes, [
            for (final MapEntry(key: type, value: food)
                in report.foodByType.entries)
              _Line(
                '${type.shortLabel(l10n)} (${l10n.progressDays(food.days)})',
                l10n.progressEatenOfGoal(
                  energy(food.kcal),
                  energy(food.kcalGoal),
                ),
              ),
          ]),
        if (weight != null)
          _Section('progress-weight', l10n.progressWeight, [
            if (weight.count == 1)
              _Line(l10n.progressLatest, unit.format(context, weight.last))
            else ...[
              _Line(
                l10n.progressWeightRange(
                  unit.format(context, weight.first),
                  unit.format(context, weight.last),
                ),
                '',
              ),
              _Line(
                l10n.progressChange,
                _signed(context, weight.last - weight.first),
              ),
            ],
          ]),
        if (report.workouts.isNotEmpty)
          _Section('progress-workouts', l10n.progressWorkouts, [
            _Line(
              l10n.progressCount,
              '${report.workouts.length}',
              before: '${before.workouts.length}',
            ),
            _Line(
              l10n.progressTime,
              l10n.gymMinutes(report.workoutMinutes.round()),
              before: before.workouts.isEmpty
                  ? null
                  : l10n.gymMinutes(before.workoutMinutes.round()),
            ),
            if (report.volume > 0)
              _Line(
                l10n.gymVolume,
                unit.formatTotal(context, report.volume),
                before: before.volume > 0
                    ? unit.formatTotal(context, before.volume)
                    : null,
              ),
            _Line(l10n.progressRecords, '${report.records}'),
          ]),
        if (steps != null)
          _Section('progress-steps', l10n.steps, [
            _Line(
              l10n.progressStepsAverage,
              formatSteps(context, steps.round()),
              before: switch (before.averageSteps) {
                final steps? => formatSteps(context, steps.round()),
                null => null,
              },
            ),
            _Line(
              l10n.progressStepsDays,
              l10n.progressOf(report.steps.length, report.length),
            ),
            if (report.partialStepDays > 0)
              _Line(l10n.progressStepsPartial, '${report.partialStepDays}'),
          ]),
        const SizedBox(height: Dimens.spacing24),
      ],
    );
  }

  String _signed(BuildContext context, double kg) {
    final text = unit.format(context, kg.abs());
    if (unit.number(kg.abs()) == '0') return text;
    return kg > 0 ? '+$text' : '−$text';
  }
}

class _Section extends StatelessWidget {
  final String id;
  final String title;
  final List<Widget> lines;

  const _Section(this.id, this.title, this.lines);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: Dimens.spacing16),
    child: Semantics(
      identifier: id,
      child: AppCard(
        padding: const EdgeInsets.all(Dimens.spacing16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            ...lines,
          ],
        ),
      ),
    ),
  );
}

class _Line extends StatelessWidget {
  final String label;
  final String value;

  /// The same value of the days before.
  final String? before;

  const _Line(this.label, this.value, {this.before});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: Dimens.spacing8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: Dimens.spacing8,
        children: [
          Expanded(child: Text(label)),
          if (value.isNotEmpty)
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(value, style: text.titleSmall, textAlign: TextAlign.end),
                  if (before case final before?)
                    Text(
                      physiqueStringsOf(context).progressBefore(before),
                      style: text.bodySmall,
                      textAlign: TextAlign.end,
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
