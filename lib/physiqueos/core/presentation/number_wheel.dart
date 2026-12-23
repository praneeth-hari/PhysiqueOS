// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// A wheel of numbers. What it starts on is on it, also between the steps.
class NumberWheel extends StatefulWidget {
  final String id;
  final String title;

  /// Shows [title] above the wheel; else only a screen reader says it.
  final bool showsTitle;
  final double from;
  final double to;
  final double step;
  final double initial;
  final String Function(double value) label;
  final ValueChanged<double> onChanged;

  const NumberWheel({
    super.key,
    required this.id,
    required this.title,
    this.showsTitle = true,
    required this.from,
    required this.to,
    required this.step,
    required this.initial,
    required this.label,
    required this.onChanged,
  });

  @override
  State<NumberWheel> createState() => _NumberWheelState();
}

class _NumberWheelState extends State<NumberWheel> {
  late final List<double> _values = () {
    final values = [
      for (var value = widget.from; value <= widget.to; value += widget.step)
        value,
    ];
    // To the cent: pounds come back from kilograms with a rest.
    final initial = (widget.initial * 100).roundToDouble() / 100;
    if (!values.contains(initial)) {
      values
        ..add(initial)
        ..sort();
    }
    return values;
  }();
  late final _controller = FixedExtentScrollController(
    initialItem: _values.indexOf((widget.initial * 100).roundToDouble() / 100),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scale = MediaQuery.textScalerOf(context).scale(10) / 10;
    final extent = 42 * scale.clamp(1.0, 1.6);
    return Column(
      children: [
        if (widget.showsTitle)
          Text(
            widget.title,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        Semantics(
          identifier: widget.id,
          label: widget.title,
          child: SizedBox(
            height: extent * 4,
            child: CupertinoPicker.builder(
              scrollController: _controller,
              itemExtent: extent,
              squeeze: 1.1,
              diameterRatio: 1.4,
              selectionOverlay: CupertinoPickerDefaultSelectionOverlay(
                background: theme.colorScheme.onSurface.withValues(alpha: 0.09),
              ),
              onSelectedItemChanged: (index) =>
                  widget.onChanged(_values[index]),
              childCount: _values.length,
              itemBuilder: (context, index) => Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    widget.label(_values[index]),
                    maxLines: 1,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontSize: 25,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
