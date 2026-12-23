// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:opennutritracker/core/styles/dimens.dart';

/// The choice between a few views of a page, as on an iPhone.
class PhysiqueSegments<T extends Object> extends StatelessWidget {
  final T selected;
  final List<({T value, String id, String label})> segments;
  final ValueChanged<T> onSelect;

  /// Whether a longer label gets more room.
  final bool isProportional;

  const PhysiqueSegments({
    super.key,
    required this.selected,
    required this.segments,
    required this.onSelect,
    this.isProportional = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.4,
      child: CupertinoSlidingSegmentedControl<T>(
        groupValue: selected,
        proportionalWidth: isProportional,
        backgroundColor: theme.colorScheme.onSurface.withValues(alpha: 0.09),
        thumbColor: theme.brightness == Brightness.dark
            ? const Color(0xFF6A6D76)
            : Colors.white,
        onValueChanged: (value) {
          if (value != null) onSelect(value);
        },
        children: {
          for (final segment in segments)
            segment.value: Semantics(
              identifier: segment.id,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: Dimens.spacing8),
                child: Text(
                  segment.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),
            ),
        },
      ),
    );
  }
}
