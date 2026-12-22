// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:logging/logging.dart';
import 'package:opennutritracker/core/presentation/widgets/app_card.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/physiqueos/features/recap/domain/recap_service.dart';
import 'package:opennutritracker/physiqueos/features/recap/presentation/recap_screen.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// Opens the weekly recap.
class RecapTile extends StatelessWidget {
  final String id;
  final String title;
  final String subtitle;

  const RecapTile({
    super.key,
    required this.id,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) => AppCard(
    child: Semantics(
      identifier: id,
      child: ListTile(
        leading: const Icon(Icons.auto_awesome_mosaic_rounded),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () => RecapScreen.open(context),
      ),
    ),
  );
}

/// Home's card (seam S3) on Sundays: this week's recap is ready. Takes no space
/// on other days, or when nothing was logged.
class RecapCard extends StatefulWidget {
  const RecapCard({super.key});

  @override
  State<RecapCard> createState() => _RecapCardState();
}

class _RecapCardState extends State<RecapCard>
    with AutomaticKeepAliveClientMixin {
  static final _log = Logger('RecapCard');

  bool _ready = false;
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
  void didUpdateWidget(RecapCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    _read();
  }

  Future<void> _read() async {
    final read = ++_reads;
    var ready = false;
    try {
      ready = await locator<RecapService>().ready() != null;
    } on Object catch (e, stack) {
      _log.warning('Could not make the weekly recap', e, stack);
    }
    if (mounted && read == _reads) setState(() => _ready = ready);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (!_ready) return const SizedBox.shrink();
    final l10n = physiqueStringsOf(context);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Dimens.spacing16,
        vertical: Dimens.spacing8,
      ),
      child: RecapTile(
        id: 'home-recap',
        title: l10n.recapReady,
        subtitle: l10n.recapReadyHint,
      ),
    );
  }
}
