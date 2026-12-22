// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/presentation/widgets/app_card.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/features/add_meal/domain/entity/meal_entity.dart';
import 'package:opennutritracker/physiqueos/core/presentation/save_or_tell.dart';
import 'package:opennutritracker/physiqueos/features/diet/domain/dairy_check.dart';
import 'package:opennutritracker/physiqueos/features/diet/domain/diet_service.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

// The widgets of seam S7. Each takes no space until the user avoids dairy.

/// Builds only while the user avoids dairy.
class _WhenAvoiding extends StatelessWidget {
  final Widget Function(BuildContext context, DietService diet) builder;

  const _WhenAvoiding(this.builder);

  @override
  Widget build(BuildContext context) {
    if (!locator.isRegistered<DietService>()) return const SizedBox.shrink();
    final diet = locator<DietService>();
    return ListenableBuilder(
      listenable: diet,
      builder: (context, _) =>
          diet.avoidsDairy ? builder(context, diet) : const SizedBox.shrink(),
    );
  }
}

extension DairyStatusView on DairyStatus {
  String label(PhysiqueStrings l10n) => switch (this) {
    DairyStatus.contains => l10n.dietContains,
    DairyStatus.mayContain => l10n.dietMayContain,
    DairyStatus.likelyFree => l10n.dietLikelyFree,
    DairyStatus.unknown => l10n.dietUnknown,
  };

  IconData get icon => switch (this) {
    DairyStatus.contains => Icons.warning_amber_rounded,
    DairyStatus.mayContain => Icons.error_outline_rounded,
    DairyStatus.likelyFree => Icons.check_circle_outline_rounded,
    DairyStatus.unknown => Icons.help_outline_rounded,
  };

  Color color(ColorScheme colors) => switch (this) {
    DairyStatus.contains || DairyStatus.mayContain => colors.error,
    DairyStatus.likelyFree || DairyStatus.unknown => colors.onSurfaceVariant,
  };
}

/// "Contains dairy" under a food in a list. A food nothing is known about
/// shows nothing there: it would be on most rows.
class DietBadge extends StatelessWidget {
  final MealEntity meal;

  const DietBadge({super.key, required this.meal});

  @override
  Widget build(BuildContext context) => _WhenAvoiding((context, diet) {
    final status = diet.check(meal).status;
    if (status == DairyStatus.unknown) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final color = status.color(theme.colorScheme);
    return Padding(
      padding: const EdgeInsets.only(top: Dimens.spacing4),
      child: Row(
        children: [
          Icon(status.icon, size: 14, color: color),
          const SizedBox(width: Dimens.spacing4),
          Flexible(
            child: Text(
              status.label(physiqueStringsOf(context)),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  });
}

/// Turns hiding foods with dairy on and off, beside the search sources.
class DietFilterChip extends StatelessWidget {
  const DietFilterChip({super.key});

  @override
  Widget build(BuildContext context) => _WhenAvoiding(
    (context, diet) => Padding(
      padding: const EdgeInsets.only(right: Dimens.spacing8),
      child: Semantics(
        identifier: 'add-meal-hide-dairy',
        child: FilterChip(
          label: Text(physiqueStringsOf(context).dietHideDairyChip),
          selected: diet.hidesDairy,
          onSelected: (hide) =>
              saveOrTell(context, () => diet.setPreferences(hideDairy: hide)),
        ),
      ),
    ),
  );
}

/// Says that the results are filtered, and what the filter cannot know.
class DietFilterNote extends StatelessWidget {
  const DietFilterNote({super.key});

  @override
  Widget build(BuildContext context) => _WhenAvoiding(
    (context, diet) => diet.hidesDairy
        ? Padding(
            padding: const EdgeInsets.only(top: Dimens.spacing4),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                physiqueStringsOf(context).dietHiddenNote,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          )
        : const SizedBox.shrink(),
  );
}

/// [child], unless the filter leaves [meal] out.
class DietFiltered extends StatelessWidget {
  final MealEntity meal;
  final Widget child;

  const DietFiltered({super.key, required this.meal, required this.child});

  @override
  Widget build(BuildContext context) {
    if (!locator.isRegistered<DietService>()) return child;
    final diet = locator<DietService>();
    return ListenableBuilder(
      listenable: diet,
      builder: (context, child) =>
          diet.hides(meal) ? const SizedBox.shrink() : child!,
      child: child,
    );
  }
}

/// A food's dairy answer, where it comes from, and the way to correct it.
class DietDetailCard extends StatefulWidget {
  final MealEntity meal;

  const DietDetailCard({super.key, required this.meal});

  @override
  State<DietDetailCard> createState() => _DietDetailCardState();
}

class _DietDetailCardState extends State<DietDetailCard> {
  DietService? _diet;

  @override
  void initState() {
    super.initState();
    if (!locator.isRegistered<DietService>()) return;
    _diet = locator<DietService>()..addListener(_lookUp);
    _lookUp();
  }

  // Also once the preferences have been read, or the food was replaced by its
  // full record. Asks once per product.
  void _lookUp() => _diet?.lookUp(widget.meal);

  @override
  void didUpdateWidget(DietDetailCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    _lookUp();
  }

  @override
  void dispose() {
    _diet?.removeListener(_lookUp);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _WhenAvoiding((context, diet) {
    final l10n = physiqueStringsOf(context);
    final theme = Theme.of(context);
    final (:status, :source) = diet.check(widget.meal);
    final color = status.color(theme.colorScheme);
    final corrected = source == DairySource.user;

    Widget choice(String id, String label, DairyStatus? value) => Semantics(
      identifier: 'diet-correct-$id',
      child: ChoiceChip(
        label: Text(label),
        selected: corrected ? status == value : value == null,
        onSelected: (_) =>
            saveOrTell(context, () => diet.correct(widget.meal, value)),
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(top: Dimens.spacing24),
      child: AppCard(
        padding: const EdgeInsets.all(Dimens.spacing16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(status.icon, color: color),
                const SizedBox(width: Dimens.spacing8),
                Expanded(
                  child: Text(
                    status.label(l10n),
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: color,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            Text(switch (source) {
              DairySource.user => l10n.dietFromUser,
              DairySource.catalog => l10n.dietFromCatalog,
              DairySource.openFoodFacts => l10n.dietFromOff,
              DairySource.name => l10n.dietFromName,
              DairySource.none => l10n.dietFromNone,
            }),
            const SizedBox(height: Dimens.spacing12),
            Text(l10n.dietCorrect, style: theme.textTheme.labelLarge),
            Wrap(
              spacing: Dimens.spacing8,
              children: [
                choice(
                  'contains',
                  l10n.dietCorrectContains,
                  DairyStatus.contains,
                ),
                choice('free', l10n.dietCorrectFree, DairyStatus.likelyFree),
                choice('auto', l10n.dietCorrectAuto, null),
              ],
            ),
            const SizedBox(height: Dimens.spacing8),
            Text(l10n.dietNoGuarantee, style: theme.textTheme.bodySmall),
          ],
        ),
      ),
    );
  });
}
