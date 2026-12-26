// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:opennutritracker/core/domain/usecase/get_profiles_usecase.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/physiqueos/core/brand/physiqueos_logo.dart';
import 'package:opennutritracker/physiqueos/core/theme/physique_theme.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// The opening screen: [mark] in the centre of a black screen, where the system
/// splash leaves it, gives way to six lights, one in the colour of each part of
/// the app. They spin together and burst into the "P", which moves up to make
/// room for "Hi NAME," letter by letter and "ready to train?". The words are
/// those that Today greets with. The name is the one of the active profile. A
/// tap goes on to the app at once.
///
/// Dark on every phone. [animation] runs 0 → 1 once, in [duration].
class SplashGreeting extends StatelessWidget {
  /// The system splash has the same (`splash_background`).
  static const ground = Colors.black;

  static const duration = Duration(milliseconds: 4000);

  final Animation<double> animation;
  final double markSize;
  final Widget mark;
  final VoidCallback onSkip;

  const SplashGreeting({
    super.key,
    required this.animation,
    required this.markSize,
    required this.mark,
    required this.onSkip,
  });

  static final _markLeaves = _between(0.05, 0.3, Curves.easeOut);
  static final _symbolBursts = _between(1.15, 1.75, Curves.easeOutBack);
  static final _symbolRises = _between(1.75, 2.25, Curves.easeInOutCubic);
  static final _readyAppears = _between(2.95, 3.4, Curves.easeOut);
  static final _readyOpens = _between(2.95, 3.5, Curves.easeOutBack);

  /// When the first letter of the greeting starts, and until when the last one
  /// does.
  static const _hiAt = 2.1;
  static const _lastLetterAt = 2.75;

  /// Where the "P" ends and where the words start, from the top.
  static const _symbolAt = 0.24;
  static const _wordsAt = 0.42;

  /// [from] and [to] are seconds.
  static Interval _between(double from, double to, Curve curve) {
    final all = duration.inMilliseconds / 1000;
    return Interval(from / all, to / all, curve: curve);
  }

  static String? _activeName() {
    if (!locator.isRegistered<GetProfilesUsecase>()) return null;
    final name = locator<GetProfilesUsecase>().getActiveProfile()?.name.trim();
    return name == null || name.isEmpty ? null : name;
  }

  @override
  Widget build(BuildContext context) {
    // With "reduce motion" the splash does not animate: show the end.
    final progress = MediaQuery.disableAnimationsOf(context)
        ? kAlwaysCompleteAnimation
        : animation;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Semantics(
        identifier: 'splash-skip',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onSkip,
          child: LayoutBuilder(
            builder: (context, constraints) =>
                _layers(context, constraints.biggest, progress),
          ),
        ),
      ),
    );
  }

  Widget _layers(BuildContext context, Size size, Animation<double> progress) {
    final l10n = physiqueStringsOf(context);
    final theme = Theme.of(context);
    final name = _activeName();
    // The height of the credit, at the foot of the screen.
    final foot = MediaQuery.paddingOf(context).bottom;
    final symbolHeight = math.min(
      markSize * PhysiqueOSSplashMark.symbolHeightFactor,
      size.height * 0.24,
    );
    final ready = progress.drive(CurveTween(curve: _readyAppears));

    return Stack(
      fit: StackFit.expand,
      children: [
        ExcludeSemantics(child: CustomPaint(painter: _Lights(progress, foot))),
        AnimatedBuilder(
          animation: progress,
          builder: (context, symbol) {
            final burst = _symbolBursts.transform(progress.value);
            final risen = _symbolRises.transform(progress.value);
            return Transform.translate(
              offset: Offset(0, -risen * size.height * (0.5 - _symbolAt)),
              child: Transform.scale(
                scale: burst * (1 - 0.2 * risen),
                child: symbol,
              ),
            );
          },
          child: Center(
            child: SizedBox(
              height: symbolHeight,
              child: const PhysiqueOSSymbol(color: PhysiqueOSColors.lime),
            ),
          ),
        ),
        Positioned(
          top: size.height * _wordsAt,
          left: Dimens.spacing24,
          right: Dimens.spacing24,
          bottom: foot + Dimens.spacing24,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: math.max(0, size.width - 2 * Dimens.spacing24),
              child: Column(
                children: [
                  _Letters(
                    name == null ? l10n.todayHiThere : l10n.todayHi(name),
                    animation: progress,
                    style: theme.textTheme.headlineLarge?.copyWith(
                      color: Colors.white,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: Dimens.spacing24),
                  FadeTransition(
                    opacity: ready,
                    child: ScaleTransition(
                      scale: progress.drive(
                        Tween<double>(
                          begin: 0.4,
                          end: 1,
                        ).chain(CurveTween(curve: _readyOpens)),
                      ),
                      child: DecoratedBox(
                        decoration: const ShapeDecoration(
                          color: PhysiqueOSColors.lime,
                          shape: StadiumBorder(),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: Dimens.spacing24,
                            vertical: Dimens.spacing8,
                          ),
                          child: Text(
                            l10n.todayReady,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.titleLarge?.copyWith(
                              color: PhysiqueOSColors.ink,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Center(
          child: FadeTransition(
            opacity: progress.drive(
              Tween<double>(
                begin: 1,
                end: 0,
              ).chain(CurveTween(curve: _markLeaves)),
            ),
            child: SizedBox.square(dimension: markSize, child: mark),
          ),
        ),
      ],
    );
  }
}

/// What is painted behind the words: the lights that spin together, the two
/// rings that leave where they meet, and a bar that fills until the app opens.
class _Lights extends CustomPainter {
  final Animation<double> progress;
  final double foot;

  _Lights(this.progress, this.foot) : super(repaint: progress);

  static const _colors = [
    PhysiqueOSColors.training,
    PhysiqueOSColors.food,
    PhysiqueOSColors.water,
    PhysiqueOSColors.walking,
    PhysiqueOSColors.music,
    PhysiqueOSColors.progress,
  ];

  static const _barWidth = 160.0;

  static double _part(double at, double from, double to) =>
      ((at - from) / (to - from)).clamp(0.0, 1.0);

  @override
  void paint(Canvas canvas, Size size) {
    final at = progress.value * SplashGreeting.duration.inMilliseconds / 1000;
    final center = size.center(Offset.zero);

    final shown = _part(at, 0.1, 0.35) * (1 - _part(at, 1.15, 1.3));
    if (shown > 0) {
      final turn = Curves.easeInOut.transform(_part(at, 0.1, 1.25));
      final near = Curves.easeInCubic.transform(_part(at, 0.35, 1.25));
      final radius = size.shortestSide * 0.36 * (1 - near);
      for (final (index, color) in _colors.indexed) {
        final angle = (index / _colors.length + turn * 7 / 6) * 2 * math.pi;
        canvas.drawCircle(
          center + Offset(math.sin(angle), -math.cos(angle)) * radius,
          7 + 3 * near,
          Paint()..color = color.withValues(alpha: shown),
        );
      }
    }

    for (final (delay, color) in [
      (0.0, PhysiqueOSColors.lime),
      (0.18, PhysiqueOSColors.training),
    ]) {
      final grown = _part(at, 1.2 + delay, 1.95 + delay);
      if (grown <= 0 || grown >= 1) continue;
      canvas.drawCircle(
        center,
        Curves.easeOutCubic.transform(grown) * size.shortestSide * 0.62,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = color.withValues(alpha: 1 - grown),
      );
    }

    final bar = Rect.fromLTWH(
      (size.width - _barWidth) / 2,
      size.height - foot - 4,
      _barWidth,
      4,
    );
    const round = Radius.circular(2);
    canvas.drawRRect(
      RRect.fromRectAndRadius(bar, round),
      Paint()..color = PhysiqueOSColors.slate,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(bar.left, bar.top, bar.width * progress.value, 4),
        round,
      ),
      Paint()..shader = const LinearGradient(colors: _colors).createShader(bar),
    );
  }

  @override
  bool shouldRepaint(_Lights oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.foot != foot;
}

/// [text] dropping in letter by letter. A word in a script whose letters join
/// stays whole. Read out as one text.
class _Letters extends StatelessWidget {
  final String text;
  final Animation<double> animation;
  final TextStyle? style;

  const _Letters(this.text, {required this.animation, required this.style});

  static final _latin = RegExp(r'^[\u0020-\u024F]+$');

  @override
  Widget build(BuildContext context) {
    final words = [
      for (final word in text.split(' '))
        if (word.isNotEmpty)
          _latin.hasMatch(word) ? word.characters.toList() : [word],
    ];
    final count = words.fold(0, (sum, word) => sum + word.length);
    final step = math.min(
      0.05,
      (SplashGreeting._lastLetterAt - SplashGreeting._hiAt) /
          math.max(1, count - 1),
    );
    final size = MediaQuery.textScalerOf(context).scale(style?.fontSize ?? 32);
    var letter = 0;
    return Semantics(
      label: text,
      excludeSemantics: true,
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: size * 0.26,
        children: [
          for (final word in words)
            // A name too long for the line gets smaller instead.
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final part in word)
                    _letter(part, SplashGreeting._hiAt + letter++ * step),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _letter(String part, double at) {
    final appearing = animation.drive(
      CurveTween(
        curve: SplashGreeting._between(at, at + 0.4, Curves.easeOutBack),
      ),
    );
    return AnimatedBuilder(
      animation: appearing,
      builder: (context, child) {
        final missing = 1 - appearing.value;
        return Opacity(
          opacity: appearing.value.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, missing * 24),
            child: Transform.rotate(angle: missing * 0.2, child: child),
          ),
        );
      },
      child: Text(part, style: style),
    );
  }
}
