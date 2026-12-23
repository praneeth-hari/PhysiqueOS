// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/safe_url_launcher.dart';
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

/// The same in the About dialog, with a link to the original app.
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
        Semantics(
          identifier: 'about-upstream',
          link: true,
          child: TextButton(
            onPressed: () => openUrlOrShowError(context, _upstreamUrl),
            child: Row(
              children: [
                const Icon(Icons.favorite_outline_rounded),
                const SizedBox(width: Dimens.spacing8),
                Expanded(child: Text(l10n.creditUpstream(_upstreamName))),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// The developer's name at the foot of the opening screen.
class SplashCredit extends StatelessWidget {
  const SplashCredit({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(Dimens.spacing24),
        child: Text(
          physiqueStringsOf(context).creditDeveloper(appDeveloper),
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
