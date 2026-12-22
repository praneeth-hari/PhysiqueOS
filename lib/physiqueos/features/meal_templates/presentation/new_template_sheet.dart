// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/domain/entity/intake_type_entity.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_intake_usecase.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/calc/day_boundary_calc.dart';
import 'package:opennutritracker/core/utils/id_generator.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/physiqueos/core/presentation/load_or_retry.dart';
import 'package:opennutritracker/physiqueos/core/presentation/save_or_tell.dart';
import 'package:opennutritracker/physiqueos/features/meal_templates/data/meal_template_repository.dart';
import 'package:opennutritracker/physiqueos/features/meal_templates/domain/meal_template.dart';
import 'package:opennutritracker/physiqueos/features/meal_templates/presentation/meal_labels.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// Makes a template from what is logged on a day.
class NewTemplateSheet extends StatefulWidget {
  final DateTime day;

  const NewTemplateSheet({super.key, required this.day});

  /// Whether a template was saved.
  static Future<bool> show(BuildContext context, DateTime day) async =>
      await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        useSafeArea: true,
        builder: (_) => NewTemplateSheet(day: day),
      ) ??
      false;

  @override
  State<NewTemplateSheet> createState() => _NewTemplateSheetState();
}

class _NewTemplateSheetState extends State<NewTemplateSheet> {
  final _stamp = ProfileStamp.now();
  final _name = TextEditingController();
  late DateTime _day = widget.day;

  /// Null: the whole day.
  IntakeTypeEntity? _type;
  bool _chosen = false;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<({DateTime day, List<TemplateItem> items})> _load() async {
    final config = await locator<GetConfigUsecase>().getConfig();
    final day = DateTime.parse(
      DayBoundaryCalc.dayKeyOf(_day, config.dayStartOffsetTotalMinutes),
    );
    final intakes = locator<GetIntakeUsecase>();
    return (
      day: day,
      items: [
        for (final read in [
          intakes.getBreakfastIntakeByDay,
          intakes.getLunchIntakeByDay,
          intakes.getDinnerIntakeByDay,
          intakes.getSnackIntakeByDay,
        ])
          for (final intake in await read(
            day,
            dayStartOffsetHours: config.dayStartOffsetHours,
            dayStartOffsetMinutes: config.dayStartOffsetMinutes,
          ))
            if (intake.amount.isFinite && intake.amount > 0)
              TemplateItem.fromIntake(intake),
      ],
    );
  }

  Future<void> _pickDay(DateTime day) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: day,
      firstDate: DateTime(day.year - 2),
      lastDate: day.isAfter(DateTime.now()) ? day : DateTime.now(),
    );
    if (picked != null && mounted) setState(() => _day = picked);
  }

  Future<void> _save(List<TemplateItem> items) async {
    setState(() => _saving = true);
    final saved = await saveOrTell(
      context,
      () => locator<MealTemplateRepository>().save(
        MealTemplate(
          id: IdGenerator.getUniqueID(),
          name: _name.text.trim(),
          isDay: _type == null,
          items: items,
        ),
        startedOn: _stamp,
      ),
    );
    if (!mounted) return;
    if (saved) {
      Navigator.pop(context, true);
    } else {
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: EdgeInsets.fromLTRB(
      Dimens.spacing16,
      0,
      Dimens.spacing16,
      Dimens.spacing16 + MediaQuery.viewInsetsOf(context).bottom,
    ),
    child: LoadOrRetry(key: ValueKey(_day), load: _load, builder: _form),
  );

  Widget _form(
    BuildContext context,
    ({DateTime day, List<TemplateItem> items}) logged,
    Future<void> Function() reload,
  ) {
    final l10n = physiqueStringsOf(context);
    final types = {for (final item in logged.items) item.type};
    if (!_chosen && types.length == 1) _type = types.single;
    if (_type != null && !types.contains(_type)) _type = null;
    final items = [
      for (final item in logged.items)
        if (_type == null || item.type == _type) item,
    ];

    Widget choice(String id, String label, IntakeTypeEntity? type) => Semantics(
      identifier: 'new-template-$id',
      child: ChoiceChip(
        label: Text(label),
        selected: _type == type,
        onSelected: (_) => setState(() {
          _type = type;
          _chosen = true;
        }),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.templatesNew, style: Theme.of(context).textTheme.titleLarge),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Semantics(
            identifier: 'new-template-day',
            child: TextButton.icon(
              icon: const Icon(Icons.calendar_today_rounded),
              label: Text(dayLabel(context, logged.day)),
              onPressed: () => _pickDay(logged.day),
            ),
          ),
        ),
        if (logged.items.isEmpty)
          Text(l10n.templatesNewEmpty)
        else ...[
          Text(l10n.templatesNewWhat),
          Wrap(
            spacing: Dimens.spacing8,
            children: [
              for (final type in IntakeTypeEntity.values)
                if (types.contains(type))
                  choice(type.name, type.label(context), type),
              choice('whole-day', l10n.templatesNewDay, null),
            ],
          ),
          for (final item in items)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(item.meal.name ?? '?'),
            ),
          Semantics(
            identifier: 'new-template-name',
            child: TextField(
              controller: _name,
              maxLength: 80,
              decoration: InputDecoration(labelText: l10n.templatesName),
              onChanged: (_) => setState(() {}),
            ),
          ),
          const SizedBox(height: Dimens.spacing8),
          Semantics(
            identifier: 'new-template-save',
            child: FilledButton(
              onPressed: _saving || _name.text.trim().isEmpty
                  ? null
                  : () => _save(items),
              child: Text(S.of(context).buttonSaveLabel),
            ),
          ),
        ],
      ],
    );
  }
}
