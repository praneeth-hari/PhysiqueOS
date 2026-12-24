// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/safe_url_launcher.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/exercise_library.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

const appDeveloper = 'Hari Praneeth';

/// The app PhysiqueOS is built on.
const _upstreamName = 'OpenNutriTracker';
const _upstreamUrl = 'https://github.com/simonoppowa/OpenNutriTracker';

/// Who developed the app, and what it is based on: on the first page of
/// onboarding and at the end of Settings.
class AppCredits extends StatelessWidget {
  const AppCredits({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: Dimens.spacing8),
      child: Column(
        children: [
          Text(
            l10n.creditDeveloper(appDeveloper),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            l10n.creditUpstream(_upstreamName),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// The same in the About dialog, with links to the original app and to the
/// source of the exercises, whose licence asks for one.
class AppCreditsLinks extends StatelessWidget {
  const AppCreditsLinks({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.creditDeveloper(appDeveloper),
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: Dimens.spacing8),
        for (final (id, icon, text, url) in [
          (
            'about-upstream',
            Icons.favorite_outline_rounded,
            l10n.creditUpstream(_upstreamName),
            _upstreamUrl,
          ),
          (
            'about-exercises',
            Icons.fitness_center_rounded,
            l10n.gymExerciseCredit(ExerciseLibrary.creditName),
            ExerciseLibrary.creditUrl,
          ),
        ])
          Semantics(
            identifier: id,
            link: true,
            child: TextButton(
              onPressed: () => openUrlOrShowError(context, url),
              child: Row(
                children: [
                  Icon(icon),
                  const SizedBox(width: Dimens.spacing8),
                  Expanded(child: Text(text)),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// The developer's name at the foot of the opening screen, there when the
/// photos in its place have gone. [animation] is that of `SplashGreeting`.
class SplashCredit extends StatelessWidget {
  final Animation<double> animation;

  const SplashCredit({super.key, required this.animation});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return FadeTransition(
      opacity: MediaQuery.disableAnimationsOf(context)
          ? kAlwaysCompleteAnimation
          : animation.drive(CurveTween(curve: const Interval(0.72, 0.85))),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(Dimens.spacing24),
          child: Text(
            physiqueStringsOf(context).creditDeveloper(appDeveloper),
            textAlign: TextAlign.center,
            // On the opening screen's black, on every phone.
            style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white60),
          ),
        ),
      ),
    );
  }
}
