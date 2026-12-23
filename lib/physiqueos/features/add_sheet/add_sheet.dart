// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/domain/entity/intake_type_entity.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/navigation_options.dart';
import 'package:opennutritracker/features/add_meal/presentation/add_meal_screen.dart';
import 'package:opennutritracker/features/add_meal/presentation/add_meal_type.dart';
import 'package:opennutritracker/features/home/presentation/bloc/home_bloc.dart';
import 'package:opennutritracker/features/scanner/scanner_screen.dart';
import 'package:opennutritracker/physiqueos/core/store/physique_store.dart';
import 'package:opennutritracker/physiqueos/core/theme/physique_theme.dart';
import 'package:opennutritracker/physiqueos/features/add_sheet/add_meals.dart';
import 'package:opennutritracker/physiqueos/features/add_sheet/add_sheet_frame.dart';
import 'package:opennutritracker/physiqueos/features/add_sheet/add_water.dart';
import 'package:opennutritracker/physiqueos/features/add_sheet/add_workouts.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/workout_repository.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// Whether the Add sheet is ours (seam S8). Not in upstream's own tests.
bool get isPhysiqueOSAddSheet =>
    locator.isRegistered<PhysiqueStore>() &&
    locator.isRegistered<WorkoutRepository>();

enum _Part { meals, water, workouts }

/// Everything that can be logged for [day]: a search, the scanner, and below
/// the round buttons the meals, the water or the workouts.
class AddSheet extends StatefulWidget {
  final DateTime day;
  final bool showsActivities;
  final bool usesImperialUnits;

  /// The meal that food goes to when the user names none.
  final IntakeTypeEntity? meal;

  /// Opens on the meals instead of the water.
  final bool startsWithMeals;

  const AddSheet({
    super.key,
    required this.day,
    required this.showsActivities,
    required this.usesImperialUnits,
    this.meal,
    this.startsWithMeals = false,
  });

  @override
  State<AddSheet> createState() => _AddSheetState();
}

class _AddSheetState extends State<AddSheet> {
  /// Water and workouts are logged as of now, so only on today's page. Today
  /// is by the clock and, after midnight, still the day before it for a user
  /// whose day ends later.
  late final bool _isToday = [
    DateTime.now(),
    if (locator.isRegistered<HomeBloc>()) locator<HomeBloc>().currentDay,
  ].any((today) => DateUtils.isSameDay(today, widget.day));

  late final bool _hasWater = _isToday && locator.isRegistered<HomeBloc>();
  late _Part _part = _hasWater && !widget.startsWithMeals
      ? _Part.water
      : _Part.meals;

  IntakeTypeEntity get _meal => widget.meal ?? IntakeTypeEntity.snack;

  void _search() => Navigator.of(context)
    ..pop()
    ..pushNamed(
      NavigationOptions.addMealRoute,
      arguments: AddMealScreenArguments(
        AddMealExtension.fromIntakeTypeEntity(_meal),
        widget.day,
        startsSearch: true,
      ),
    );

  void _scan() => Navigator.of(context)
    ..pop()
    ..pushNamed(
      NavigationOptions.scannerRoute,
      arguments: ScannerScreenArguments(widget.day, _meal),
    );

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    final scheme = Theme.of(context).colorScheme;
    _RoundButton part(
      _Part part,
      String id,
      IconData icon,
      Color color,
      String label,
    ) => _RoundButton(
      id: id,
      icon: icon,
      color: color,
      label: label,
      isSelected: _part == part,
      onTap: () => setState(() => _part = part),
    );
    return AddSheetFrame(
      title: l10n.addTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Dimens.spacing16,
              vertical: Dimens.spacing8,
            ),
            child: Semantics(
              identifier: 'add-search',
              button: true,
              child: Material(
                color: scheme.onSurface.withValues(alpha: 0.08),
                shape: const StadiumBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: _search,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: Dimens.spacing16,
                      vertical: Dimens.spacing12,
                    ),
                    child: Row(
                      spacing: Dimens.spacing8,
                      children: [
                        Icon(
                          Icons.search_rounded,
                          color: scheme.onSurfaceVariant,
                        ),
                        Expanded(
                          child: Text(
                            l10n.addSearch,
                            style: Theme.of(context).textTheme.bodyLarge
                                ?.copyWith(color: scheme.onSurfaceVariant),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Dimens.spacing12,
              vertical: Dimens.spacing8,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final button in [
                  part(
                    _Part.meals,
                    'add-meal',
                    Icons.restaurant_rounded,
                    PhysiqueOSColors.food,
                    l10n.addMeal,
                  ),
                  _RoundButton(
                    id: 'add-scan',
                    icon: Icons.qr_code_scanner_rounded,
                    color: scheme.brightness == Brightness.dark
                        ? const Color(0xFFE8EAEE)
                        : const Color(0xFFD9DCE3),
                    label: l10n.addScan,
                    onTap: _scan,
                  ),
                  if (_hasWater)
                    part(
                      _Part.water,
                      'add-water',
                      Icons.water_drop_outlined,
                      PhysiqueOSColors.water,
                      l10n.todayWater,
                    ),
                  if (_isToday || widget.showsActivities)
                    part(
                      _Part.workouts,
                      'add-workout',
                      Icons.fitness_center_rounded,
                      PhysiqueOSColors.training,
                      l10n.gymWorkout,
                    ),
                ])
                  Expanded(child: button),
              ],
            ),
          ),
          AnimatedSize(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: switch (_part) {
              _Part.meals => AddMeals(
                day: widget.day,
                suggested: widget.meal,
                usesImperialUnits: widget.usesImperialUnits,
              ),
              _Part.water => AddWater(
                usesImperialUnits: widget.usesImperialUnits,
              ),
              _Part.workouts => AddWorkouts(
                day: widget.day,
                canStart: _isToday,
                showsActivities: widget.showsActivities,
              ),
            },
          ),
        ],
      ),
    );
  }
}

/// A round button with its name below. With [isSelected] given it chooses what
/// the sheet shows, and has a ring while that is on.
class _RoundButton extends StatelessWidget {
  final String id;
  final IconData icon;
  final Color color;
  final String label;
  final bool? isSelected;
  final VoidCallback onTap;

  const _RoundButton({
    required this.id,
    required this.icon,
    required this.color,
    required this.label,
    this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      identifier: id,
      button: true,
      selected: isSelected,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          spacing: Dimens.spacing4,
          children: [
            Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  width: 2,
                  color: isSelected ?? false
                      ? theme.colorScheme.onSurface
                      : Colors.transparent,
                ),
              ),
              child: CircleAvatar(
                radius: 29,
                backgroundColor: color,
                foregroundColor: PhysiqueOSColors.ink,
                child: Icon(icon, size: 26),
              ),
            ),
            // Four side by side have no room to grow much.
            MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.3,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(label, style: theme.textTheme.bodyMedium),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
