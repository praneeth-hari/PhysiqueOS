// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/domain/entity/intake_entity.dart';
import 'package:opennutritracker/core/domain/entity/intake_type_entity.dart';
import 'package:opennutritracker/core/domain/usecase/get_intake_usecase.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/navigation_options.dart';
import 'package:opennutritracker/features/add_meal/presentation/add_meal_screen.dart';
import 'package:opennutritracker/features/add_meal/presentation/add_meal_type.dart';
import 'package:opennutritracker/features/add_meal/presentation/widgets/meal_item_card.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/physiqueos/core/presentation/inset_group.dart';
import 'package:opennutritracker/physiqueos/core/theme/physique_theme.dart';
import 'package:opennutritracker/physiqueos/features/meal_templates/data/meal_template_repository.dart';
import 'package:opennutritracker/physiqueos/features/meal_templates/presentation/meal_templates_screen.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// The Add sheet's ways to log food for [day]: under a meal, once more, from a
/// recipe or a template.
class AddMeals extends StatefulWidget {
  final DateTime day;
  final IntakeTypeEntity? suggested;
  final bool usesImperialUnits;

  const AddMeals({
    super.key,
    required this.day,
    required this.suggested,
    required this.usesImperialUnits,
  });

  @override
  State<AddMeals> createState() => _AddMealsState();
}

class _AddMealsState extends State<AddMeals> {
  // Unique foods, the latest first.
  final Future<List<IntakeEntity>> _recent =
      locator.isRegistered<GetIntakeUsecase>()
      ? locator<GetIntakeUsecase>().getRecentIntake()
      : Future.value(const []);

  void _open(AddMealType type) => Navigator.of(context)
    ..pop()
    ..pushNamed(
      NavigationOptions.addMealRoute,
      arguments: AddMealScreenArguments(type, widget.day),
    );

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    final s = S.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InsetGroup(
          children: [
            for (final (type, id, title, color) in [
              (
                AddMealType.breakfastType,
                'add-item-breakfast',
                s.breakfastLabel,
                const Color(0xFFC77700),
              ),
              (
                AddMealType.lunchType,
                'add-item-lunch',
                s.lunchLabel,
                const Color(0xFF5F9E0F),
              ),
              (
                AddMealType.dinnerType,
                'add-item-dinner',
                s.dinnerLabel,
                const Color(0xFF1C76D2),
              ),
              (
                AddMealType.snackType,
                'add-item-snack',
                s.snackLabel,
                const Color(0xFF7C4DE8),
              ),
            ])
              InsetTile(
                id: id,
                icon: type.getIntakeType().getIconData(),
                color: color,
                title: title,
                value: type.getIntakeType() == widget.suggested
                    ? s.suggestedLabel
                    : null,
                onTap: () => _open(type),
              ),
          ],
        ),
        InsetGroup(
          children: [
            InsetTile(
              id: 'add-item-recipes',
              icon: Icons.menu_book_rounded,
              color: const Color(0xFFB0620A),
              title: s.recipesLabel,
              onTap: () => Navigator.of(context)
                ..pop()
                ..pushNamed(NavigationOptions.recipesRoute),
            ),
            if (locator.isRegistered<MealTemplateRepository>())
              InsetTile(
                id: 'add-item-templates',
                icon: Icons.dynamic_feed_rounded,
                color: PhysiqueOSColors.leaf,
                title: l10n.templatesTitle,
                subtitle: l10n.templatesAddSheetHelp,
                onTap: () {
                  final navigator = Navigator.of(context)..pop();
                  MealTemplatesScreen.open(navigator.context, widget.day);
                },
              ),
          ],
        ),
        FutureBuilder(
          future: _recent,
          builder: (context, snapshot) {
            final recent = snapshot.data ?? const [];
            if (recent.isEmpty) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.fromLTRB(
                Dimens.spacing16,
                Dimens.spacing20,
                Dimens.spacing16,
                0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(left: Dimens.spacing4),
                    child: Semantics(
                      header: true,
                      child: Text(
                        l10n.addRecent,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                  ),
                  for (final (index, intake) in recent.take(4).indexed)
                    MealItemCard(
                      day: widget.day,
                      mealEntity: intake.meal,
                      addMealType: AddMealExtension.fromIntakeTypeEntity(
                        intake.type,
                      ),
                      usesImperialUnits: widget.usesImperialUnits,
                      favouriteSemanticsIdentifier:
                          'add-item-recent-favourite-${index + 1}',
                    ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}
