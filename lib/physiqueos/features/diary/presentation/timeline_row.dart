// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/presentation/widgets/meal_value_unit_text.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/energy_display.dart';
import 'package:opennutritracker/physiqueos/features/diary/domain/day_timeline.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

const _ring = 26.0;
const _timeWidth = 56.0;
const _top = 12.0;

bool _isLarge(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(10) > 13;

/// A food on the line of the day: a check when it is logged, a ring when it is
/// planned, and the next one on a card of its own.
class TimelineRow extends StatelessWidget {
  final String id;
  final TimelineEntry entry;
  final String meal;

  /// Whether any food of the day has a time, so all make room for it.
  final bool hasTimes;
  final bool isNext;
  final bool isFirst;

  /// Whether a long name is shown in full, as the next one's always is.
  final bool isOpen;
  final bool usesImperialUnits;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  /// Null when it is logged, and while another one is being logged.
  final VoidCallback? onLog;
  final VoidCallback onEdit;

  /// The user's own picture of this meal.
  final File? picture;

  const TimelineRow({
    super.key,
    required this.id,
    required this.entry,
    required this.meal,
    required this.hasTimes,
    required this.isNext,
    required this.isFirst,
    required this.isOpen,
    required this.usesImperialUnits,
    required this.onTap,
    required this.onLongPress,
    required this.onLog,
    required this.onEdit,
    this.picture,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    final theme = Theme.of(context);
    final quiet = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final when = entry.planned?.when;
    final intake = entry.intake;
    final numbers = [
      // In place of the time.
      if (when == null) meal else if (_isLarge(context)) when,
      EnergyDisplay.formatWithUnit(context, entry.kcal),
      if (entry.protein.isFinite) l10n.diaryProtein(entry.protein.round()),
    ].join(', ');
    final ImageProvider<Object>? photo = switch (picture) {
      final file? => ResizeImage(FileImage(file), width: 160),
      null => photoOf(entry.name),
    };
    return _Line(
      hasTimes: hasTimes,
      time: when,
      isFirst: isFirst,
      isNext: isNext,
      sign: entry.isLogged ? _Sign.check : _Sign.ring,
      onTap: onTap,
      onLongPress: onLongPress,
      id: id,
      texts: [
        Text(
          entry.name ?? '?',
          maxLines: isNext || isOpen ? null : 2,
          overflow: isNext || isOpen ? null : TextOverflow.ellipsis,
          style: theme.textTheme.titleSmall?.copyWith(
            fontSize: 15,
            color: entry.isLogged || isNext
                ? theme.colorScheme.onSurface
                : theme.colorScheme.onSurfaceVariant,
          ),
        ),
        // A meal of a plan is measured in percent: all of it says nothing.
        if (intake == null ||
            (intake.meal.mealUnit == '%' && intake.amount == 100))
          Text(numbers, style: quiet)
        else
          MealValueUnitText(
            value: intake.amount,
            meal: intake.meal,
            usesImperialUnits: usesImperialUnits,
            prefix: '$numbers, ',
            textStyle: quiet,
          ),
      ],
      photo: photo,
      button: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!entry.isLogged)
            Semantics(
              identifier: '$id-log',
              container: true,
              label: l10n.diaryLogFood(entry.name ?? '?'),
              button: true,
              excludeSemantics: true,
              onTap: onLog,
              child: isNext
                  ? _LogButton(onPressed: onLog, label: l10n.diaryLog)
                  : TextButton(onPressed: onLog, child: Text(l10n.diaryLog)),
            ),
          Semantics(
            identifier: '$id-edit',
            container: true,
            label: l10n.diaryEditFood(entry.name ?? '?'),
            button: true,
            excludeSemantics: true,
            onTap: onEdit,
            child: TextButton(
              onPressed: onEdit,
              style: TextButton.styleFrom(
                foregroundColor: theme.colorScheme.onSurfaceVariant,
              ),
              child: Text(l10n.diaryEdit),
            ),
          ),
        ],
      ),
    );
  }

  /// Our photo of a dish, for foods that are plainly this dish.
  static AssetImage? photoOf(String? name) {
    final words = name?.toLowerCase() ?? '';
    return words.contains('chicken') && RegExp(r'\brice\b').hasMatch(words)
        ? const AssetImage('assets/physiqueos/photos/chicken-rice.webp')
        : null;
  }
}

/// The end of the line: where more food is logged.
class TimelineAdd extends StatelessWidget {
  final bool hasTimes;
  final bool isFirst;
  final bool isNext;
  final VoidCallback onAdd;

  const TimelineAdd({
    super.key,
    required this.hasTimes,
    required this.isFirst,
    required this.isNext,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    final theme = Theme.of(context);
    return _Line(
      hasTimes: hasTimes,
      isFirst: isFirst,
      isNext: isNext,
      isLast: true,
      sign: _Sign.plus,
      id: 'diary-add',
      onTap: onAdd,
      texts: [
        Text(
          l10n.diaryAdd,
          style: theme.textTheme.titleSmall?.copyWith(
            fontSize: 15,
            color: isNext
                ? theme.colorScheme.onSurface
                : theme.colorScheme.onSurfaceVariant,
          ),
        ),
        if (isFirst)
          Text(
            l10n.diaryEmpty,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
      ],
      button: isNext
          ? ExcludeSemantics(
              child: _LogButton(onPressed: onAdd, label: l10n.diaryLog),
            )
          : null,
    );
  }
}

class _LogButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final String label;

  const _LogButton({required this.onPressed, required this.label});

  @override
  Widget build(BuildContext context) => FilledButton(
    style: FilledButton.styleFrom(
      minimumSize: const Size(64, 44),
      padding: const EdgeInsets.symmetric(horizontal: Dimens.spacing16),
    ),
    onPressed: onPressed,
    child: Text(label),
  );
}

enum _Sign { check, ring, plus }

class _Line extends StatelessWidget {
  final String id;
  final bool hasTimes;
  final String? time;
  final bool isFirst;
  final bool isLast;
  final bool isNext;
  final _Sign sign;
  final List<Widget> texts;
  final ImageProvider? photo;
  final Widget? button;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  const _Line({
    required this.id,
    required this.hasTimes,
    this.time,
    required this.isFirst,
    this.isLast = false,
    required this.isNext,
    required this.sign,
    required this.texts,
    this.photo,
    this.button,
    this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isLarge = _isLarge(context);
    final showsTime = hasTimes && !isLarge;
    final start = Dimens.spacing12 + (showsTime ? _timeWidth + 8 : 0);
    final radius = BorderRadius.circular(26);
    return Semantics(
      identifier: id,
      container: true,
      child: Material(
        color: isNext ? theme.cardColorOf : Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          onLongPress: onLongPress,
          child: CustomPaint(
            painter: _ThreadPainter(
              x: start + _ring / 2,
              isFirst: isFirst,
              isLast: isLast,
              isRtl: Directionality.of(context) == TextDirection.rtl,
              color: scheme.onSurface.withValues(alpha: 0.16),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 60),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: Dimens.spacing12,
                  vertical: _top,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (showsTime)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(
                          top: 4,
                          end: 8,
                        ),
                        child: SizedBox(
                          width: _timeWidth,
                          child: Text(
                            time ?? '',
                            textAlign: TextAlign.end,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                    _signOf(scheme),
                    const SizedBox(width: Dimens.spacing12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 2,
                        children: [
                          const SizedBox(height: 1),
                          ...texts,
                          if (isLarge) ?button,
                        ],
                      ),
                    ),
                    if (photo case final photo?)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(
                          start: Dimens.spacing8,
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image(
                            image: photo,
                            width: 48,
                            height: 48,
                            fit: BoxFit.cover,
                            excludeFromSemantics: true,
                            // The file may be gone.
                            errorBuilder: (_, _, _) =>
                                const SizedBox.square(dimension: 48),
                          ),
                        ),
                      ),
                    if (!isLarge && button != null)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(
                          start: Dimens.spacing8,
                        ),
                        child: button,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _signOf(ColorScheme scheme) {
    final isCheck = sign == _Sign.check;
    final color = isCheck || isNext ? scheme.primary : scheme.onSurfaceVariant;
    return Container(
      width: _ring,
      height: _ring,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isCheck ? color : null,
        border: Border.all(color: color, width: 2),
      ),
      child: switch (sign) {
        _Sign.check => Icon(
          Icons.check_rounded,
          size: 16,
          color: scheme.onPrimary,
        ),
        _Sign.ring => null,
        _Sign.plus => Icon(Icons.add_rounded, size: 16, color: color),
      },
    );
  }
}

extension on ThemeData {
  Color get cardColorOf => brightness == Brightness.dark
      ? const Color(0xFF1C1E23)
      : const Color(0xFFFFFFFF);
}

/// The line behind the signs, with a gap around each.
class _ThreadPainter extends CustomPainter {
  final double x;
  final bool isFirst;
  final bool isLast;
  final bool isRtl;
  final Color color;

  const _ThreadPainter({
    required this.x,
    required this.isFirst,
    required this.isLast,
    required this.isRtl,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final x = isRtl ? size.width - this.x : this.x;
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2;
    if (!isFirst) canvas.drawLine(Offset(x, 0), Offset(x, _top), paint);
    if (!isLast) {
      canvas.drawLine(Offset(x, _top + _ring), Offset(x, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(_ThreadPainter old) =>
      x != old.x ||
      isFirst != old.isFirst ||
      isLast != old.isLast ||
      isRtl != old.isRtl ||
      color != old.color;
}
