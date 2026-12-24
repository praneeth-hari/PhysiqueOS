// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:opennutritracker/core/domain/usecase/get_profiles_usecase.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/physiqueos/core/brand/splash_lifts.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// The opening screen: [mark] in the centre of a black screen, where the system
/// splash leaves it, gives way to three lifts ([SplashLifts]). They slide on to
/// a photo, and "Hi NAME," and "ready to train?" appear below that, word by
/// word. The words are those that Today greets with. The name is the active
/// profile's, which `NameCard` asks for. A tap goes on to the app at once.
///
/// Dark on every phone, as the photos are. [animation] runs 0 → 1 once, in
/// [duration].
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

  static const _photo = AssetImage('assets/physiqueos/photos/opening.webp');
  static const _photoShape = 780 / 1125;

  static final _markLeaves = _between(0.05, 0.25, Curves.easeOut);
  static final _photoAppears = _between(1.85, 2.05, Curves.easeOut);
  static final _photoSettles = _between(1.75, 3.45, Curves.easeOutCubic);

  /// When the first word appears, and when "ready to train?" starts at the
  /// earliest.
  static const _hiAt = 2.2;
  static const _readyAt = 2.8;
  static const _wordAfterWord = 0.13;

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
    final l10n = physiqueStringsOf(context);
    final name = _activeName();
    // With "reduce motion" the splash does not animate: show the end.
    final progress = MediaQuery.disableAnimationsOf(context)
        ? kAlwaysCompleteAnimation
        : animation;
    final style = Theme.of(
      context,
    ).textTheme.headlineLarge?.copyWith(color: Colors.white, height: 1.15);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Semantics(
        identifier: 'splash-skip',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onSkip,
          child: _layers(context, progress, name, style, l10n),
        ),
      ),
    );
  }

  Widget _layers(
    BuildContext context,
    Animation<double> progress,
    String? name,
    TextStyle? style,
    PhysiqueStrings l10n,
  ) => Stack(
    fit: StackFit.expand,
    children: [
      LayoutBuilder(
        builder: (context, constraints) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: _picture(progress)),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: constraints.maxHeight * 0.45,
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  Dimens.spacing24,
                  Dimens.spacing16,
                  Dimens.spacing24,
                  Dimens.spacing16,
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.bottomStart,
                  child: SizedBox(
                    width: constraints.maxWidth - 2 * Dimens.spacing24,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _Words(
                          name == null ? l10n.todayHiThere : l10n.todayHi(name),
                          animation: progress,
                          from: _hiAt,
                          style: style,
                        ),
                        _Words(
                          l10n.todayReady,
                          animation: progress,
                          from: _readyAt,
                          style: style,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // The credit's place, at the foot of the screen.
            SizedBox(height: MediaQuery.paddingOf(context).bottom),
          ],
        ),
      ),
      SplashLifts(
        seconds: progress.drive(
          Tween(begin: 0, end: duration.inMilliseconds / 1000),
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

  /// As wide as the screen, down to the words. On a wide screen the whole of
  /// it, in the middle. Its edges go into the ground.
  Widget _picture(Animation<double> progress) => FadeTransition(
    opacity: progress.drive(CurveTween(curve: _photoAppears)),
    child: ScaleTransition(
      scale: progress.drive(
        Tween<double>(
          begin: 1.16,
          end: 1,
        ).chain(CurveTween(curve: _photoSettles)),
      ),
      alignment: Alignment.bottomCenter,
      child: LayoutBuilder(
        builder: (context, constraints) => Align(
          alignment: Alignment.bottomCenter,
          child: AspectRatio(
            aspectRatio: _photoShape,
            child: _faded(
              Alignment.topCenter,
              Alignment.bottomCenter,
              const [0, 0.08, 0.72, 1],
              constraints.maxWidth / constraints.maxHeight <= _photoShape
                  ? const Image(image: _photo, fit: BoxFit.cover)
                  : _faded(
                      Alignment.centerLeft,
                      Alignment.centerRight,
                      const [0, 0.2, 0.8, 1],
                      const Image(image: _photo, fit: BoxFit.cover),
                    ),
            ),
          ),
        ),
      ),
    ),
  );

  static Widget _faded(
    Alignment begin,
    Alignment end,
    List<double> stops,
    Widget child,
  ) => DecoratedBox(
    position: DecorationPosition.foreground,
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: begin,
        end: end,
        colors: const [ground, Color(0x00000000), Color(0x00000000), ground],
        stops: stops,
      ),
    ),
    child: child,
  );
}

/// The words of [text] one after the other: each gets sharp and moves up a
/// little. Read out as one text.
class _Words extends StatelessWidget {
  final String text;
  final Animation<double> animation;
  final double from;
  final TextStyle? style;

  const _Words(
    this.text, {
    required this.animation,
    required this.from,
    required this.style,
  });

  @override
  Widget build(BuildContext context) {
    final words = text.split(' ').where((word) => word.isNotEmpty).toList();
    final size = MediaQuery.textScalerOf(context).scale(style?.fontSize ?? 32);
    return Semantics(
      label: text,
      excludeSemantics: true,
      child: Wrap(
        spacing: size * 0.26,
        children: [
          for (final (index, word) in words.indexed)
            _word(
              word,
              from + math.min(index, 3) * SplashGreeting._wordAfterWord,
            ),
        ],
      ),
    );
  }

  Widget _word(String word, double at) {
    final appearing = animation.drive(
      CurveTween(
        curve: SplashGreeting._between(at, at + 0.55, Curves.easeOutCubic),
      ),
    );
    return FadeTransition(
      opacity: appearing,
      child: AnimatedBuilder(
        animation: appearing,
        builder: (context, child) {
          final missing = 1 - appearing.value;
          return Transform.translate(
            offset: Offset(0, missing * 26),
            child: ImageFiltered(
              enabled: missing > 0,
              imageFilter: ImageFilter.blur(
                sigmaX: missing * 6,
                sigmaY: missing * 6,
                tileMode: TileMode.decal,
              ),
              child: child,
            ),
          );
        },
        child: Text(word, style: style),
      ),
    );
  }
}
