// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:logging/logging.dart';
import 'package:opennutritracker/core/presentation/widgets/app_card.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/energy_display.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/physiqueos/features/meal_ideas/domain/meal_ideas_service.dart';
import 'package:opennutritracker/physiqueos/features/meal_ideas/domain/nutrition.dart';
import 'package:opennutritracker/physiqueos/features/meal_ideas/presentation/meal_ideas_screen.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// Home's card (seam S3) with what is left to eat today. Opens the ideas.
class MealIdeasCard extends StatefulWidget {
  const MealIdeasCard({super.key});

  @override
  State<MealIdeasCard> createState() => _MealIdeasCardState();
}

class _MealIdeasCardState extends State<MealIdeasCard>
    with AutomaticKeepAliveClientMixin {
  static final _log = Logger('MealIdeasCard');

  DayNutrition? _today;
  int _reads = 0;

  // Built anew on scrolling back, it would grow and make the page jump.
  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _read();
  }

  // Home rebuilds after each of its reloads.
  @override
  void didUpdateWidget(MealIdeasCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    _read();
  }

  Future<void> _read() async {
    final read = ++_reads;
    DayNutrition? today;
    try {
      today = await locator<MealIdeasService>().nutrition();
    } on Object catch (e, stack) {
      _log.warning('Could not read what is left today', e, stack);
    }
    if (mounted && read == _reads) setState(() => _today = today);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final left = _today?.left;
    if (left == null) return const SizedBox.shrink();
    final l10n = physiqueStringsOf(context);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Dimens.spacing16,
        vertical: Dimens.spacing8,
      ),
      child: AppCard(
        child: Semantics(
          identifier: 'home-meal-ideas',
          child: ListTile(
            leading: const Icon(Icons.restaurant_rounded),
            title: Text(l10n.ideas),
            subtitle: Text(
              left.kcal.round() < 0
                  ? l10n.ideasCardOver(
                      EnergyDisplay.formatWithUnit(context, -left.kcal),
                    )
                  : l10n.ideasCard(
                      EnergyDisplay.formatWithUnit(context, left.kcal),
                      '${left.protein < 0 ? 0 : left.protein.round()}',
                    ),
            ),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => MealIdeasScreen.open(context),
          ),
        ),
      ),
    );
  }
}
