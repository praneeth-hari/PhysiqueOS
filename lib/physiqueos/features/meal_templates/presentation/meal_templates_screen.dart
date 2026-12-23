// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/energy_display.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/physiqueos/core/presentation/load_or_retry.dart';
import 'package:opennutritracker/physiqueos/features/meal_templates/data/meal_template_repository.dart';
import 'package:opennutritracker/physiqueos/features/meal_templates/domain/meal_template.dart';
import 'package:opennutritracker/physiqueos/features/meal_templates/presentation/meal_template_screen.dart';
import 'package:opennutritracker/physiqueos/features/meal_templates/presentation/new_template_sheet.dart';
import 'package:opennutritracker/physiqueos/features/plan_import/presentation/plan_import_screen.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// The saved templates. Opening one logs it on [day].
class MealTemplatesScreen extends StatelessWidget {
  final DateTime day;

  const MealTemplatesScreen({super.key, required this.day});

  static Future<void> open(BuildContext context, DateTime day) =>
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => MealTemplatesScreen(day: day)),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.templatesTitle)),
      body: SafeArea(
        child: LoadOrRetry(
          load: () => locator<MealTemplateRepository>().getAll(),
          builder: (context, templates, reload) => ListView(
            children: [
              if (templates.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(Dimens.spacing24),
                  child: Text(l10n.templatesEmpty, textAlign: TextAlign.center),
                ),
              for (final (index, template) in templates.indexed)
                Semantics(
                  identifier: 'meal-template-${index + 1}',
                  child: ListTile(
                    leading: Icon(
                      template.isDay
                          ? Icons.calendar_today_rounded
                          : Icons.restaurant_rounded,
                    ),
                    title: Text(template.name),
                    subtitle: Text(_describe(context, l10n, template)),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () async {
                      await MealTemplateScreen.open(context, template, day);
                      await reload();
                    },
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(Dimens.spacing16),
                child: Semantics(
                  identifier: 'meal-template-new',
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.add_rounded),
                    label: Text(l10n.templatesNew),
                    onPressed: () async {
                      if (await NewTemplateSheet.show(context, day)) {
                        await reload();
                      }
                    },
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  Dimens.spacing16,
                  0,
                  Dimens.spacing16,
                  Dimens.spacing16,
                ),
                child: Semantics(
                  identifier: 'meal-template-import',
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.picture_as_pdf_rounded),
                    label: Text(l10n.planImport),
                    onPressed: () async {
                      await PlanImportScreen.open(context);
                      await reload();
                    },
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: Dimens.spacing16,
                ),
                child: Text(
                  l10n.templatesCopyHelp,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _describe(
    BuildContext context,
    PhysiqueStrings l10n,
    MealTemplate template,
  ) => [
    l10n.templatesFoods(template.items.length),
    EnergyDisplay.formatWithUnit(context, template.kcal),
  ].join(' · ');
}
