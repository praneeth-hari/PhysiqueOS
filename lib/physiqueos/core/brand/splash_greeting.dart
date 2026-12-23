// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:opennutritracker/core/domain/usecase/get_profiles_usecase.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// The opening screen: [mark] in the centre of a black screen, where the system
/// splash leaves it, gives way to a photo, and "Hi NAME," and then "ready to
/// train?" appear below that. The words are those that Today greets with. The
/// name is the active profile's, which `NameCard` asks for.
///
/// Dark on every phone, as the photo is. [animation] runs 0 → 1 once. The last
/// third is almost still, to be read.
class SplashGreeting extends StatelessWidget {
  /// The system splash has the same (`splash_background`).
  static const ground = Colors.black;

  final Animation<double> animation;
  final double markSize;
  final Widget mark;

  const SplashGreeting({
    super.key,
    required this.animation,
    required this.markSize,
    required this.mark,
  });

  static const _photo = AssetImage('assets/physiqueos/photos/opening.webp');
  static const _photoShape = 780 / 1125;

  static const _markLeaves = Interval(0.05, 0.25, curve: Curves.easeOut);
  static const _photoAppears = Interval(0.12, 0.45, curve: Curves.easeOut);
  static const _photoSettles = Interval(0.12, 1, curve: Curves.easeOutCubic);
  static const _hiAppears = Interval(0.16, 0.38, curve: Curves.easeOutCubic);
  static const _readyAppears = Interval(0.4, 0.62, curve: Curves.easeOutCubic);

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
      child: Stack(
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
                            _Appearing(
                              animation: progress,
                              interval: _hiAppears,
                              child: Text(
                                name == null
                                    ? l10n.todayHiThere
                                    : l10n.todayHi(name),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: style,
                              ),
                            ),
                            _Appearing(
                              animation: progress,
                              interval: _readyAppears,
                              child: Text(l10n.todayReady, style: style),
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
      ),
    );
  }

  /// As wide as the screen, down to the words. On a wide screen the whole of
  /// it, in the middle. Its edges go into the ground.
  Widget _picture(Animation<double> progress) => FadeTransition(
    opacity: progress.drive(CurveTween(curve: _photoAppears)),
    child: ScaleTransition(
      scale: progress.drive(
        Tween<double>(
          begin: 1.06,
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

/// Fades [child] in while it moves up a little.
class _Appearing extends StatelessWidget {
  final Animation<double> animation;
  final Interval interval;
  final Widget child;

  const _Appearing({
    required this.animation,
    required this.interval,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final appearing = animation.drive(CurveTween(curve: interval));
    return FadeTransition(
      opacity: appearing,
      child: SlideTransition(
        position: appearing.drive(
          Tween(begin: const Offset(0, 0.5), end: Offset.zero),
        ),
        child: child,
      ),
    );
  }
}
