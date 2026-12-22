// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:logging/logging.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// Loads a screen's data: a spinner, then [builder], or a message and a retry
/// button. `reload` keeps the old data on screen until the new is there.
class LoadOrRetry<T extends Object> extends StatefulWidget {
  final Future<T> Function() load;
  final Widget Function(
    BuildContext context,
    T data,
    Future<void> Function() reload,
  )
  builder;

  /// For a page that stays mounted: loads again when this fires, and whenever
  /// the page is back on top of the screens opened from it.
  final Listenable? refreshOn;

  const LoadOrRetry({
    super.key,
    required this.load,
    required this.builder,
    this.refreshOn,
  });

  @override
  State<LoadOrRetry<T>> createState() => _LoadOrRetryState<T>();
}

class _LoadOrRetryState<T extends Object> extends State<LoadOrRetry<T>> {
  T? _data;
  bool _failed = false;
  int _loads = 0;
  bool _wasOnTop = true;

  @override
  void initState() {
    super.initState();
    widget.refreshOn?.addListener(_load);
    _load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.refreshOn == null) return;
    final isOnTop = ModalRoute.isCurrentOf(context) ?? true;
    if (isOnTop && !_wasOnTop) _load();
    _wasOnTop = isOnTop;
  }

  @override
  void dispose() {
    widget.refreshOn?.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) return;
    final load = ++_loads;
    T? data;
    try {
      data = await widget.load();
    } on Object catch (e, stack) {
      Logger('PhysiqueOS').severe('Could not load a screen', e, stack);
    }
    if (!mounted || load != _loads) return;
    setState(() {
      _data = data;
      _failed = data == null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_data case final data?) return widget.builder(context, data, _load);
    if (!_failed) return const Center(child: CircularProgressIndicator());
    final l10n = physiqueStringsOf(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Dimens.spacing24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.physiqueLoadError, textAlign: TextAlign.center),
            const SizedBox(height: Dimens.spacing12),
            Semantics(
              identifier: 'physique-retry',
              child: FilledButton(
                onPressed: () {
                  setState(() => _failed = false);
                  _load();
                },
                child: Text(l10n.targetsRetry),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
