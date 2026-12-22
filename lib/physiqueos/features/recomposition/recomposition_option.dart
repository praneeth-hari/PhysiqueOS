// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/domain/entity/user_entity.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/physiqueos/features/recomposition/recomposition.dart';
import 'package:opennutritracker/physiqueos/features/recomposition/recomposition_screen.dart';
import 'package:opennutritracker/physiqueos/features/targets/presentation/apply_targets_today.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// The goal's name in place of "maintain weight", or null (seam S14).
String? recompositionGoalName(BuildContext context) =>
    Recomposition.instance?.isChosen.value ?? false
    ? physiqueStringsOf(context).recompositionName
    : null;

/// Rebuilds a goal's name when the choice is read or changed (seam S14).
class FollowsRecomposition extends StatelessWidget {
  final WidgetBuilder builder;

  const FollowsRecomposition({super.key, required this.builder});

  @override
  Widget build(BuildContext context) => switch (Recomposition.instance) {
    null => builder(context),
    final recomposition => ListenableBuilder(
      listenable: recomposition.isChosen,
      builder: (context, _) => builder(context),
    ),
  };
}

/// Another goal was picked and stored on the profile (seam S14).
Future<void> leaveRecomposition() async {
  final recomposition = Recomposition.instance;
  if (recomposition == null || !recomposition.isChosen.value) return;
  await recomposition.leave();
  await applyTargetsToToday();
}

/// The goal in the profile's dialog, which gives way to the page about it.
List<Widget> recompositionDialogOptions(BuildContext context) => [
  if (Recomposition.instance != null)
    Semantics(
      identifier: 'goal-recomposition',
      child: SimpleDialogOption(
        onPressed: () {
          final navigator = Navigator.of(context)..pop();
          RecompositionScreen.open(navigator.context);
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(physiqueStringsOf(context).recompositionName),
            Text(
              physiqueStringsOf(context).recompositionShort,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    ),
];

/// The goal among onboarding's chips, with a button for the page about it.
class RecompositionOnboardingChip extends StatelessWidget {
  final bool selected;

  /// Null while an earlier answer is missing.
  final UserEntity? user;
  final VoidCallback onSelected;

  const RecompositionOnboardingChip({
    super.key,
    required this.selected,
    required this.user,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: Dimens.spacing4,
      children: [
        Semantics(
          identifier: 'onboarding-goal-recomposition',
          child: ChoiceChip(
            label: Text(
              l10n.recompositionName,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            selected: selected,
            onSelected: (_) => onSelected(),
          ),
        ),
        Semantics(
          identifier: 'onboarding-goal-recomposition-info',
          child: IconButton(
            tooltip: l10n.recompositionWhat,
            icon: const Icon(Icons.info_outline_rounded),
            onPressed: () async {
              if (await RecompositionScreen.explain(context, user)) {
                onSelected();
              }
            },
          ),
        ),
      ],
    );
  }
}
