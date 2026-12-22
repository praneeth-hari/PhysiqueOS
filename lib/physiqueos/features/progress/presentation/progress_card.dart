// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:logging/logging.dart';
import 'package:opennutritracker/core/presentation/widgets/app_card.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/energy_display.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/physiqueos/features/progress/domain/progress_report.dart';
import 'package:opennutritracker/physiqueos/features/progress/domain/progress_service.dart';
import 'package:opennutritracker/physiqueos/features/progress/presentation/progress_screen.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// Home's card (seam S3) with the last week. Takes no space until there is
/// something to report.
class ProgressCard extends StatefulWidget {
  const ProgressCard({super.key});

  @override
  State<ProgressCard> createState() => _ProgressCardState();
}

class _ProgressCardState extends State<ProgressCard>
    with AutomaticKeepAliveClientMixin {
  static final _log = Logger('ProgressCard');

  ProgressReport? _week;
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
  void didUpdateWidget(ProgressCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    _read();
  }

  Future<void> _read() async {
    final read = ++_reads;
    ProgressReport? week;
    try {
      week = (await locator<ProgressService>().lastDays(7)).report;
    } on Object catch (e, stack) {
      _log.warning('Could not report the last week', e, stack);
    }
    if (mounted && read == _reads) setState(() => _week = week);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final week = _week;
    if (week == null || week.isEmpty) return const SizedBox.shrink();
    final l10n = physiqueStringsOf(context);
    final food = week.food;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Dimens.spacing16,
        vertical: Dimens.spacing8,
      ),
      child: AppCard(
        child: Semantics(
          identifier: 'home-progress',
          child: ListTile(
            leading: const Icon(Icons.trending_up_rounded),
            title: Text(l10n.progress),
            subtitle: Text(
              [
                l10n.progressCard(food?.days ?? 0),
                if (food != null)
                  l10n.progressCardFood(
                    EnergyDisplay.formatWithUnit(context, food.kcal),
                  ),
              ].join(' · '),
            ),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => ProgressScreen.open(context),
          ),
        ),
      ),
    );
  }
}
