// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:opennutritracker/physiqueos/core/theme/physique_look.dart';
import 'package:opennutritracker/physiqueos/core/theme/physique_theme.dart';

/// A bar whose knob is slid to the other end to do something. A tap does it
/// too: sliding is not for every hand.
class SlideAction extends StatefulWidget {
  final String id;
  final String label;
  final IconData icon;
  final VoidCallback onDone;

  const SlideAction({
    super.key,
    required this.id,
    required this.label,
    required this.icon,
    required this.onDone,
  });

  @override
  State<SlideAction> createState() => _SlideActionState();
}

class _SlideActionState extends State<SlideAction>
    with SingleTickerProviderStateMixin {
  static const _height = 64.0;
  static const _knob = 54.0;

  /// Where the knob is: 0 at the start, 1 at the end.
  late final _place = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
  );

  @override
  void dispose() {
    _place.dispose();
    super.dispose();
  }

  void _release() {
    if (_place.value > 0.75) {
      HapticFeedback.mediumImpact();
      widget.onDone();
    }
    _place.animateBack(0, curve: Curves.easeOut);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final way = Directionality.of(context) == TextDirection.rtl ? -1 : 1;
    return Semantics(
      identifier: widget.id,
      button: true,
      label: widget.label,
      excludeSemantics: true,
      onTap: widget.onDone,
      child: LayoutBuilder(
        builder: (context, space) {
          final room = space.maxWidth - _knob - 10;
          return GestureDetector(
            onTap: widget.onDone,
            onHorizontalDragUpdate: (drag) =>
                _place.value += drag.delta.dx * way / room,
            onHorizontalDragEnd: (_) => _release(),
            onHorizontalDragCancel: _release,
            child: Container(
              constraints: const BoxConstraints(minHeight: _height),
              decoration: glass(context),
              child: AnimatedBuilder(
                animation: _place,
                builder: (context, _) => Stack(
                  alignment: AlignmentDirectional.centerStart,
                  children: [
                    Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        _knob + 14,
                        10,
                        14,
                        10,
                      ),
                      child: Opacity(
                        opacity: 1 - _place.value,
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                widget.label,
                                textAlign: TextAlign.center,
                                textScaler: MediaQuery.textScalerOf(
                                  context,
                                ).clamp(maxScaleFactor: 1.4),
                                style: theme.textTheme.titleSmall,
                              ),
                            ),
                            for (final alpha in const [0.3, 0.6, 1.0])
                              Align(
                                widthFactor: 0.5,
                                child: Icon(
                                  Icons.chevron_right_rounded,
                                  size: 20,
                                  color: PhysiqueOSColors.training.withValues(
                                    alpha: alpha,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    PositionedDirectional(
                      start: 5 + room * _place.value,
                      child: Container(
                        width: _knob,
                        height: _knob,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: PhysiqueOSColors.training,
                        ),
                        child: Icon(
                          widget.icon,
                          color: const Color(0xFF1B0C02),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
