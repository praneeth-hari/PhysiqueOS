// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:logging/logging.dart';
import 'package:opennutritracker/core/presentation/widgets/app_card.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_profile.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_service.dart';
import 'package:opennutritracker/physiqueos/features/targets/presentation/apply_day_type.dart';
import 'package:opennutritracker/physiqueos/features/targets/presentation/target_labels.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// Home's card (seam S3) to say what kind of day today is. Takes no space
/// while there is nothing to choose: no targets, or the same ones every day.
class DayTypeCard extends StatefulWidget {
  const DayTypeCard({super.key});

  @override
  State<DayTypeCard> createState() => _DayTypeCardState();
}

class _DayTypeCardState extends State<DayTypeCard>
    with AutomaticKeepAliveClientMixin {
  static final _log = Logger('DayTypeCard');

  late ProfileStamp _stamp;
  TargetToday? _today;
  bool _applying = false;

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
  void didUpdateWidget(DayTypeCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    _read();
  }

  Future<void> _read() async {
    _stamp = ProfileStamp.now();
    TargetToday? today;
    try {
      today = await locator<TargetService>().today();
    } on Object catch (e, stack) {
      _log.warning("Could not read today's day type", e, stack);
    }
    if (mounted) setState(() => _today = today);
  }

  Future<void> _apply(TargetToday today, TargetDayType type) async {
    if (_applying) return;
    setState(() => _applying = true);
    await applyDayType(context, today.day, type, startedOn: _stamp);
    if (!mounted) return;
    _applying = false;
    await _read();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final today = _today;
    if (today == null) return const SizedBox.shrink();
    final kept = today.type == null;
    final hasChoice = today.types.length > 1;
    if (!kept && !hasChoice) return const SizedBox.shrink();

    final l10n = physiqueStringsOf(context);
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Dimens.spacing16,
        Dimens.spacing8,
        Dimens.spacing16,
        Dimens.spacing8,
      ),
      child: AppCard(
        padding: const EdgeInsets.all(Dimens.spacing16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.targetsTodayTitle,
              style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            if (kept)
              Text(
                hasChoice
                    ? '${l10n.targetsTodayKept} ${l10n.targetsTodayKeptChoose}'
                    : l10n.targetsTodayKept,
              ),
            const SizedBox(height: Dimens.spacing4),
            if (hasChoice)
              Wrap(
                spacing: Dimens.spacing8,
                children: [
                  for (final type in today.types)
                    Semantics(
                      identifier: 'home-day-type-${type.name}',
                      child: ChoiceChip(
                        label: Text(type.shortLabel(l10n)),
                        selected: type == today.type,
                        onSelected: (_) {
                          if (type != today.type) _apply(today, type);
                        },
                      ),
                    ),
                ],
              )
            else
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Semantics(
                  identifier: 'home-day-type-apply',
                  child: OutlinedButton(
                    onPressed: () => _apply(today, TargetDayType.standard),
                    child: Text(l10n.targetsUseMine),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
