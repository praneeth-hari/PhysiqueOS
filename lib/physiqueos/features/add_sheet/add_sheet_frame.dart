// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/physiqueos/core/theme/physique_look.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// A sheet from below, as on an iPhone: a handle, a title and a round button
/// that closes it. Scrolls when it is taller than the screen.
class AddSheetFrame extends StatelessWidget {
  final String title;
  final Widget child;

  /// Stays below [child] while that scrolls.
  final Widget? footer;

  const AddSheetFrame({
    super.key,
    required this.title,
    required this.child,
    this.footer,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: Dimens.spacing16),
      child: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .stretch,
        children: [
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 38,
                      height: 5,
                      margin: const EdgeInsets.only(top: Dimens.spacing8),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: 0.28,
                        ),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      Dimens.spacing20,
                      Dimens.spacing4,
                      Dimens.spacing16,
                      Dimens.spacing4,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Semantics(
                            header: true,
                            child: Text(
                              title,
                              style: theme.textTheme.headlineSmall,
                            ),
                          ),
                        ),
                        Semantics(
                          identifier: 'add-close',
                          child: DecoratedBox(
                            decoration: glass(context, shape: .circle),
                            child: IconButton(
                              tooltip: physiqueStringsOf(context).addClose,
                              icon: const Icon(Icons.close_rounded, size: 20),
                              onPressed: () => Navigator.of(context).pop(),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  child,
                ],
              ),
            ),
          ),
          ?footer,
        ],
      ),
    );
  }
}
