// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/domain/entity/config_entity.dart';
import 'package:opennutritracker/core/domain/entity/user_entity.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/calc/calorie_goal_calc.dart';
import 'package:opennutritracker/core/utils/calc/macro_calc.dart';
import 'package:opennutritracker/core/utils/calc/unit_calc.dart';
import 'package:opennutritracker/core/utils/custom_text_input_formatter.dart';
import 'package:opennutritracker/core/utils/energy_display.dart';
import 'package:opennutritracker/core/utils/energy_unit_provider.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_calculator.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_profile.dart';
import 'package:opennutritracker/physiqueos/features/targets/presentation/day_targets_draft.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';
import 'package:provider/provider.dart';

/// Edits the targets of one kind of day in [draft], and shows what they come
/// to. Every change is written to [draft] before [onChanged] is called.
class DayTargetsEditor extends StatelessWidget {
  /// Macros given in grams are called out when they are further than this
  /// from the calorie target.
  static const _macroTolerance = 0.05;

  final String idPrefix;
  final DayTargetsDraft draft;

  /// What [draft] works out to, or null while it is not valid.
  final BaseTargets? base;
  final UserEntity user;
  final ConfigEntity config;
  final VoidCallback onChanged;

  const DayTargetsEditor({
    super.key,
    required this.idPrefix,
    required this.draft,
    required this.base,
    required this.user,
    required this.config,
    required this.onChanged,
  });

  void _change(VoidCallback change) {
    change();
    onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    final s = S.of(context);
    final base = this.base;
    const gap = SizedBox(height: Dimens.spacing12);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Label(l10n.targetsCalories),
        _choices<bool>(
          selected: draft.fixedKcal,
          options: [
            (false, 'calories-calculated', l10n.targetsCaloriesCalculated),
            (true, 'calories-fixed', l10n.targetsCaloriesFixed),
          ],
          onSelected: (fixed) => draft.fixedKcal = fixed,
        ),
        if (draft.fixedKcal)
          _kcalField(context, l10n)
        else
          Text(l10n.targetsCaloriesCalculatedHelp),
        const SizedBox(height: Dimens.spacing16),
        _Label(l10n.targetsMacros),
        _choices<MacroMode>(
          selected: draft.macroMode,
          options: [
            (MacroMode.percent, 'macros-percent', l10n.targetsMacrosPercent),
            (MacroMode.grams, 'macros-grams', l10n.targetsMacrosGrams),
            (
              MacroMode.bodyWeight,
              'macros-body-weight',
              l10n.targetsMacrosBodyWeight,
            ),
          ],
          onSelected: (mode) => draft.macroMode = mode,
        ),
        ...switch (draft.macroMode) {
          MacroMode.percent => [
            Text(
              l10n.targetsMacrosPercentHelp(
                _percent(
                  config.userCarbGoalPct,
                  MacroCalc.defaultCarbsPercentageGoal,
                ),
                _percent(
                  config.userFatGoalPct,
                  MacroCalc.defaultFatsPercentageGoal,
                ),
                _percent(
                  config.userProteinGoalPct,
                  MacroCalc.defaultProteinsPercentageGoal,
                ),
              ),
            ),
          ],
          MacroMode.grams => [
            _field(
              id: 'carbs',
              label: l10n.targetsCarbs,
              unit: s.gramUnit,
              value: draft.carbs,
              max: MacroTarget.maxGrams,
              onChanged: (value) => draft.carbs = value,
            ),
            gap,
            _field(
              id: 'fat',
              label: l10n.targetsFat,
              unit: s.gramUnit,
              value: draft.fat,
              max: MacroTarget.maxGrams,
              onChanged: (value) => draft.fat = value,
            ),
            gap,
            _field(
              id: 'protein',
              label: l10n.targetsProtein,
              unit: s.gramUnit,
              value: draft.protein,
              max: MacroTarget.maxGrams,
              onChanged: (value) => draft.protein = value,
            ),
          ],
          MacroMode.bodyWeight => [
            Text(l10n.targetsMacrosBodyWeightHelp),
            gap,
            _field(
              id: 'protein-per-kg',
              label: l10n.targetsProteinPerKg,
              unit: l10n.targetsUnitGramsPerKg,
              value: draft.proteinPerKg,
              max: BodyWeightMacros.maxProteinPerKg,
              decimals: 2,
              onChanged: (value) => draft.proteinPerKg = value,
            ),
            gap,
            _Label(l10n.targetsFatAs),
            _choices<bool>(
              selected: draft.fatByPercent,
              options: [
                (false, 'fat-body-weight', l10n.targetsFatAsBodyWeight),
                (true, 'fat-percent', l10n.targetsFatAsPercent),
              ],
              onSelected: (percent) => draft.fatByPercent = percent,
            ),
            if (draft.fatByPercent)
              _field(
                id: 'fat-share',
                label: l10n.targetsFatPercent,
                unit: '%',
                value: draft.fatPercent,
                max: 100,
                onChanged: (value) => draft.fatPercent = value,
              )
            else
              _field(
                id: 'fat-per-kg',
                label: l10n.targetsFatPerKg,
                unit: l10n.targetsUnitGramsPerKg,
                value: draft.fatPerKg,
                max: FatPerKg.max,
                decimals: 2,
                onChanged: (value) => draft.fatPerKg = value,
              ),
          ],
        },
        if (base != null) ...[
          const Divider(height: Dimens.spacing24),
          _Label(l10n.targetsBeforeActivity),
          _Result(base: base),
          ..._warnings(context, l10n, base),
        ],
      ],
    );
  }

  static int _percent(double? fraction, double fallback) =>
      ((fraction ?? fallback) * 100).round();

  List<Widget> _warnings(
    BuildContext context,
    PhysiqueStrings l10n,
    BaseTargets base,
  ) {
    final s = S.of(context);
    return [
      if (base.belowRecommendedKcal)
        _Warning(
          id: '$idPrefix-warning-low',
          title: s.lowKcalWarningTitle,
          text: s.lowKcalWarningBody(
            CalorieGoalCalc.recommendedDailyKcalFloor(
              gender: user.gender,
              caloriesProfile: user.caloriesProfile,
            ).round(),
          ),
        ),
      if (base.macrosExceedKcal)
        _Warning(
          id: '$idPrefix-warning-exceed',
          text: l10n.targetsWarnMacrosExceed,
        )
      else if (draft.macroMode == MacroMode.grams &&
          (base.macroKcal - base.kcal).abs() > base.kcal * _macroTolerance)
        _Warning(
          id: '$idPrefix-warning-differ',
          text: l10n.targetsWarnMacrosDiffer(
            EnergyDisplay.formatWithUnit(context, base.macroKcal),
            EnergyDisplay.formatWithUnit(context, base.kcal),
          ),
        ),
    ];
  }

  Widget _kcalField(BuildContext context, PhysiqueStrings l10n) {
    final usesKj = context.watch<EnergyUnitProvider>().usesKilojoules;
    double shown(double kcal) => usesKj ? UnitCalc.kcalToKj(kcal) : kcal;
    return _field(
      id: 'calories',
      label: l10n.targetsCaloriesField,
      unit: EnergyDisplay.unitLabel(context),
      value: switch (draft.kcal) {
        final kcal? => shown(kcal).roundToDouble(),
        null => null,
      },
      min: shown(FixedKcal.min).roundToDouble(),
      max: shown(FixedKcal.max).roundToDouble(),
      decimals: 0,
      // Only what is typed is converted: a rounded kJ value left alone must
      // not change the stored kcal.
      onChanged: (value) => draft.kcal = value == null || !usesKj
          ? value
          : UnitCalc.kjToKcal(value),
    );
  }

  Widget _field({
    required String id,
    required String label,
    required String unit,
    required double? value,
    required double max,
    required ValueChanged<double?> onChanged,
    double min = 0,
    int decimals = 1,
  }) => _NumberField(
    key: ValueKey(id),
    identifier: '$idPrefix-$id',
    label: label,
    unit: unit,
    initialValue: value,
    min: min,
    max: max,
    decimals: decimals,
    onChanged: (value) => _change(() => onChanged(value)),
  );

  /// Chips, not segments: they wrap on a narrow screen or with large text.
  Widget _choices<T>({
    required T selected,
    required List<(T, String, String)> options,
    required ValueChanged<T> onSelected,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: Dimens.spacing8),
    child: Wrap(
      spacing: Dimens.spacing8,
      children: [
        for (final (value, id, label) in options)
          Semantics(
            identifier: '$idPrefix-$id',
            child: ChoiceChip(
              label: Text(label),
              selected: value == selected,
              onSelected: (_) => _change(() => onSelected(value)),
            ),
          ),
      ],
    ),
  );
}

class _Label extends StatelessWidget {
  final String text;

  const _Label(this.text);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: Dimens.spacing4),
    child: Text(
      text,
      style: Theme.of(
        context,
      ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
    ),
  );
}

class _NumberField extends StatelessWidget {
  final String identifier;
  final String label;
  final String unit;
  final double? initialValue;
  final double min;
  final double max;
  final int decimals;
  final ValueChanged<double?> onChanged;

  const _NumberField({
    super.key,
    required this.identifier,
    required this.label,
    required this.unit,
    required this.initialValue,
    required this.min,
    required this.max,
    required this.decimals,
    required this.onChanged,
  });

  /// The theme's outline would put the label across the edge of the fill.
  static const _border = UnderlineInputBorder(
    borderRadius: Dimens.borderRadiusS,
    borderSide: BorderSide.none,
  );

  /// Without the zeros a whole number or a short fraction ends in.
  String _text(double value) => value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(decimals).replaceFirst(RegExp(r'\.?0+$'), '');

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    return Semantics(
      identifier: identifier,
      child: TextFormField(
        initialValue: switch (initialValue) {
          final value? => _text(value),
          null => '',
        },
        decoration: InputDecoration(
          labelText: label,
          suffixText: unit,
          errorMaxLines: 2,
          border: _border,
          enabledBorder: _border,
          focusedBorder: _border.copyWith(
            borderSide: BorderSide(
              color: Theme.of(context).colorScheme.primary,
              width: 2,
            ),
          ),
        ),
        keyboardType: TextInputType.numberWithOptions(decimal: decimals > 0),
        inputFormatters: CustomTextInputFormatter.doubleOnly(
          maxDecimals: decimals,
        ),
        onChanged: (text) => onChanged(double.tryParse(text)),
        validator: (text) {
          final value = double.tryParse(text ?? '');
          return value == null || !value.isFinite || value < min || value > max
              ? l10n.targetsRangeError(_text(min), _text(max))
              : null;
        },
      ),
    );
  }
}

/// The day's goals before activity.
class _Result extends StatelessWidget {
  final BaseTargets base;

  const _Result({required this.base});

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          EnergyDisplay.formatWithUnit(context, base.kcal),
          style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
        Wrap(
          spacing: Dimens.spacing16,
          children: [
            for (final (label, grams) in [
              (l10n.targetsCarbs, base.carbs),
              (l10n.targetsFat, base.fat),
              (l10n.targetsProtein, base.protein),
            ])
              Text('$label ${l10n.targetsGrams(grams.round())}'),
          ],
        ),
      ],
    );
  }
}

class _Warning extends StatelessWidget {
  final String id;
  final String? title;
  final String text;

  const _Warning({required this.id, required this.text, this.title});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      identifier: id,
      container: true,
      child: Padding(
        padding: const EdgeInsets.only(top: Dimens.spacing12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.info_outline_rounded,
              size: 20,
              color: theme.colorScheme.error,
            ),
            const SizedBox(width: Dimens.spacing8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (title case final title?)
                    Text(title, style: theme.textTheme.titleSmall),
                  Text(text),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
