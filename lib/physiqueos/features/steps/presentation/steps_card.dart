// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:logging/logging.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/presentation/widgets/app_card.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/physiqueos/features/steps/data/step_repository.dart';
import 'package:opennutritracker/physiqueos/features/steps/domain/daily_steps.dart';
import 'package:opennutritracker/physiqueos/features/steps/domain/step_service.dart';
import 'package:opennutritracker/physiqueos/features/steps/presentation/step_labels.dart';
import 'package:opennutritracker/physiqueos/features/steps/presentation/steps_screen.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// Home's card (seam S3) with today's steps. Takes no space when the user does
/// not track activities.
class StepsCard extends StatefulWidget {
  const StepsCard({super.key});

  @override
  State<StepsCard> createState() => _StepsCardState();
}

class _StepsCardState extends State<StepsCard>
    with AutomaticKeepAliveClientMixin {
  static final _log = Logger('StepsCard');

  final _changed = locator<StepService>().changed;
  DailySteps? _today;
  int _reads = 0;

  // Built anew on scrolling back, it would grow and make the page jump.
  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _changed.addListener(_read);
    _read();
  }

  // Home rebuilds after each of its reloads.
  @override
  void didUpdateWidget(StepsCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    _read();
  }

  @override
  void dispose() {
    _changed.removeListener(_read);
    super.dispose();
  }

  Future<void> _read() async {
    final read = ++_reads;
    DailySteps? today;
    try {
      if ((await locator<GetConfigUsecase>().getConfig())
          .showActivityTracking) {
        today = await locator<StepRepository>().get(
          await locator<StepService>().today(),
        );
      }
    } on Object catch (e, stack) {
      _log.warning("Could not read today's steps", e, stack);
    }
    if (mounted && read == _reads) setState(() => _today = today);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final today = _today;
    if (today == null) return const SizedBox.shrink();
    final l10n = physiqueStringsOf(context);
    final steps = today.steps;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Dimens.spacing16,
        vertical: Dimens.spacing8,
      ),
      child: AppCard(
        child: Semantics(
          identifier: 'home-steps',
          child: ListTile(
            leading: const Icon(Icons.directions_walk_rounded),
            title: Text(
              steps == null
                  ? l10n.steps
                  : '${l10n.steps}: ${formatSteps(context, steps)}',
            ),
            subtitle: Text(today.source?.label(l10n) ?? l10n.stepsNone),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => StepsScreen.open(context),
          ),
        ),
      ),
    );
  }
}
