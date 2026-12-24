// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:math' as math;

import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:logging/logging.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/calc/day_boundary_calc.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/physiqueos/core/theme/physique_theme.dart';
import 'package:opennutritracker/physiqueos/features/add_sheet/add_sheet_frame.dart';
import 'package:opennutritracker/physiqueos/features/add_sheet/add_water.dart';
import 'package:opennutritracker/physiqueos/features/steps/data/step_repository.dart';
import 'package:opennutritracker/physiqueos/features/steps/domain/daily_steps.dart';
import 'package:opennutritracker/physiqueos/features/steps/domain/step_service.dart';
import 'package:opennutritracker/physiqueos/features/steps/presentation/step_labels.dart';
import 'package:opennutritracker/physiqueos/features/steps/presentation/steps_screen.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// Today's water, and beside it today's steps (seam S3). Without the steps when
/// the user does not track activities.
class TodayTiles extends StatefulWidget {
  final int waterMl;
  final int waterGoalMl;
  final bool usesImperialUnits;

  const TodayTiles({
    super.key,
    required this.waterMl,
    required this.waterGoalMl,
    required this.usesImperialUnits,
  });

  @override
  State<TodayTiles> createState() => _TodayTilesState();
}

class _TodayTilesState extends State<TodayTiles>
    with AutomaticKeepAliveClientMixin {
  static final _log = Logger('TodayTiles');

  final _service = locator.isRegistered<StepService>()
      ? locator<StepService>()
      : null;

  /// Of the last seven days, today last.
  List<DailySteps>? _steps;

  /// Whether nothing counts steps, so none will come by themselves.
  bool _isOff = false;
  int _reads = 0;

  // Built anew on scrolling back, it would change and make the page jump.
  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _service?.changed.addListener(_read);
    _read();
  }

  // Home rebuilds after each of its reloads.
  @override
  void didUpdateWidget(TodayTiles oldWidget) {
    super.didUpdateWidget(oldWidget);
    _read();
  }

  @override
  void dispose() {
    _service?.changed.removeListener(_read);
    super.dispose();
  }

  Future<void> _read() async {
    final service = _service;
    if (service == null) return;
    final read = ++_reads;
    List<DailySteps>? steps;
    var isOff = false;
    try {
      if ((await locator<GetConfigUsecase>().getConfig())
          .showActivityTracking) {
        final today = DateTime.parse(await service.today());
        final days = await locator<StepRepository>().getAll();
        isOff =
            service.phone.isSupported &&
            !await service.healthConnect.isAvailable() &&
            !(await locator<StepRepository>().countsWithPhone() &&
                await service.phone.isAllowed());
        steps = [
          for (var ago = 6; ago >= 0; ago--)
            days[DayBoundaryCalc.dayKeyOf(
                  DateTime(today.year, today.month, today.day - ago),
                  null,
                )] ??
                const DailySteps(),
        ];
      }
    } on Object catch (e, stack) {
      _log.warning("Could not read today's steps", e, stack);
    }
    if (!mounted || read != _reads) return;
    setState(() {
      _steps = steps;
      _isOff = isOff;
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final tiles = [_water(context), if (_steps case final steps?) _walk(steps)];
    // Side by side there is no room for large text.
    final isWide = MediaQuery.textScalerOf(context).scale(10) <= 14;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Dimens.spacing16,
        vertical: Dimens.spacing4,
      ),
      child: isWide
          ? IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: Dimens.spacing8,
                children: [for (final tile in tiles) Expanded(child: tile)],
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: Dimens.spacing8,
              children: tiles,
            ),
    );
  }

  Widget _water(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    String amount(int ml) =>
        formatWater(context, ml, usesImperialUnits: widget.usesImperialUnits);
    return _Tile(
      id: 'home-water-chip',
      icon: Icons.water_drop_outlined,
      label: l10n.todayWater,
      value: amount(widget.waterMl),
      detail: widget.waterGoalMl > 0
          ? l10n.todayOfGoal(amount(widget.waterGoalMl))
          : null,
      color: PhysiqueOSColors.water,
      onLight: const Color(0xFF0F5CAB),
      dark: const Color(0xFF0A1B30),
      light: const Color(0xFFDCEBFB),
      picture: _WavePainter(
        widget.waterGoalMl <= 0 ? 0 : widget.waterMl / widget.waterGoalMl,
      ),
      onTap: () => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (_) => AddSheetFrame(
          title: l10n.todayWater,
          child: AddWater(usesImperialUnits: widget.usesImperialUnits),
        ),
      ),
    );
  }

  Widget _walk(List<DailySteps> days) {
    final l10n = physiqueStringsOf(context);
    final today = days.last;
    return _Tile(
      id: 'home-steps',
      icon: Icons.directions_walk_rounded,
      label: l10n.steps,
      value: today.steps == null ? '–' : formatSteps(context, today.steps!),
      detail: today.steps == null
          ? (_isOff ? l10n.stepsOff : l10n.stepsNone)
          : today.source?.label(l10n) ?? '',
      color: PhysiqueOSColors.walking,
      onLight: const Color(0xFF7A5A00),
      dark: const Color(0xFF201A07),
      light: const Color(0xFFFFF1C2),
      picture: _HillPainter([for (final day in days) day.steps ?? 0]),
      onTap: () => StepsScreen.open(context),
    );
  }
}

class _Tile extends StatelessWidget {
  final String id;
  final IconData icon;
  final String label;
  final String value;
  final String? detail;
  final Color color;

  /// [color] for text on [light].
  final Color onLight;
  final Color dark;
  final Color light;
  final CustomPainter picture;
  final VoidCallback onTap;

  const _Tile({
    required this.id,
    required this.icon,
    required this.label,
    required this.value,
    required this.detail,
    required this.color,
    required this.onLight,
    required this.dark,
    required this.light,
    required this.picture,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final texts = theme.textTheme;
    final isDark = theme.brightness == Brightness.dark;
    final accent = isDark ? color : onLight;
    return Semantics(
      identifier: id,
      button: true,
      child: Material(
        color: isDark ? dark : light,
        borderRadius: BorderRadius.circular(28),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            children: [
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 46,
                child: CustomPaint(painter: picture),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 58),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Row(
                      spacing: Dimens.spacing4,
                      children: [
                        Icon(icon, size: 18, color: accent),
                        Expanded(
                          child: Text(
                            label,
                            style: texts.labelMedium?.copyWith(color: accent),
                          ),
                        ),
                      ],
                    ),
                    Text(value, style: texts.headlineSmall),
                    if (detail case final detail?)
                      Text(
                        detail,
                        style: texts.bodySmall?.copyWith(
                          color: isDark
                              ? const Color(0xFFA9ADB6)
                              : const Color(0xFF50555E),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Water that stands as high as the share of the goal that was drunk.
class _WavePainter extends CustomPainter {
  final double share;

  const _WavePainter(this.share);

  @override
  void paint(Canvas canvas, Size size) {
    if (share <= 0) return;
    final level = size.height * (1 - 0.8 * share.clamp(0.0, 1.0));
    Path wave(double phase, double lift) {
      final path = Path()..moveTo(0, size.height);
      for (var x = 0.0; x <= size.width + 4; x += 4) {
        path.lineTo(
          x,
          level + lift + 4 * math.sin(phase + x / size.width * 2 * math.pi),
        );
      }
      return path..lineTo(size.width + 4, size.height);
    }

    canvas
      ..drawPath(wave(2.6, -4), Paint()..color = const Color(0xFF1673D6))
      ..drawPath(wave(0, 4), Paint()..color = PhysiqueOSColors.water);
  }

  @override
  bool shouldRepaint(_WavePainter old) => share != old.share;
}

/// The steps of the last days, as hills. Nothing without two days to compare.
class _HillPainter extends CustomPainter {
  final List<int> days;

  const _HillPainter(this.days);

  @override
  void paint(Canvas canvas, Size size) {
    if (days.where((steps) => steps > 0).length < 2) return;
    final most = days.max;
    final apart = size.width / (days.length - 1);
    double height(int day) =>
        size.height - 4 - (size.height - 10) * days[day] / most;
    final line = Path()..moveTo(0, height(0));
    for (var day = 1; day < days.length; day++) {
      final middle = (day - 0.5) * apart;
      line.cubicTo(
        middle,
        height(day - 1),
        middle,
        height(day),
        day * apart,
        height(day),
      );
    }
    final hill = Path.from(line)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height);
    canvas
      ..drawPath(
        hill,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              PhysiqueOSColors.walking.withValues(alpha: 0.4),
              PhysiqueOSColors.walking.withValues(alpha: 0),
            ],
          ).createShader(Offset.zero & size),
      )
      ..drawPath(
        line,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..color = PhysiqueOSColors.walking,
      );
  }

  @override
  bool shouldRepaint(_HillPainter old) => !days.equals(old.days);
}
