// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

typedef UndoOffer = ScaffoldFeatureController<SnackBar, SnackBarClosedReason>;

/// Says what was [removed], with a way to get it back for a moment.
UndoOffer showUndo(
  ScaffoldMessengerState messenger,
  PhysiqueStrings l10n,
  String removed,
  VoidCallback putBack,
) {
  messenger.removeCurrentSnackBar();
  return messenger.showSnackBar(
    SnackBar(
      content: Text(removed, maxLines: 2, overflow: TextOverflow.ellipsis),
      persist: false,
      action: SnackBarAction(label: l10n.undo, onPressed: putBack),
    ),
  );
}

/// For a page whose items are removed with a tap: the way back is there only
/// as long as the page.
mixin OffersUndo<T extends StatefulWidget> on State<T> {
  UndoOffer? _offer;
  ScaffoldMessengerState? _messenger;

  void offerUndo(String removed, VoidCallback putBack) {
    final messenger = _messenger = ScaffoldMessenger.of(context);
    final offer = _offer = showUndo(
      messenger,
      physiqueStringsOf(context),
      removed,
      () {
        if (mounted) putBack();
      },
    );
    offer.closed.then((_) {
      if (identical(_offer, offer)) _offer = null;
    });
  }

  @override
  void dispose() {
    final offer = _offer;
    if (offer != null) {
      // Closing it now would build in the middle of a build.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_messenger!.mounted && identical(_offer, offer)) offer.close();
      });
    }
    super.dispose();
  }
}
