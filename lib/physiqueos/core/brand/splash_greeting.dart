// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/domain/usecase/get_profiles_usecase.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// The opening animation: [mark] starts in the centre, where the system
/// splash leaves it, and rises while "Hi NAME!" and then "Ready to train?"
/// appear below it. The name is the active profile's; without one it is "Hi!".
///
/// [animation] runs 0 → 1 once. The last third is still, to be read.
class SplashGreeting extends StatelessWidget {
  final Animation<double> animation;
  final double markSize;
  final Widget mark;

  const SplashGreeting({
    super.key,
    required this.animation,
    required this.markSize,
    required this.mark,
  });

  static const _rise = 48.0;
  static const _markRises = Interval(0, 0.3, curve: Curves.easeOutCubic);
  static const _hiAppears = Interval(0.12, 0.36, curve: Curves.easeOutCubic);
  static const _readyAppears = Interval(0.4, 0.64, curve: Curves.easeOutCubic);

  static String? _activeName() {
    if (!locator.isRegistered<GetProfilesUsecase>()) return null;
    final name = locator<GetProfilesUsecase>().getActiveProfile()?.name.trim();
    return name == null || name.isEmpty ? null : name;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    final theme = Theme.of(context);
    final name = _activeName();
    // With "reduce motion" the splash does not animate: show the end.
    final progress = MediaQuery.disableAnimationsOf(context)
        ? kAlwaysCompleteAnimation
        : animation;
    // Below the mark, and above the credit at the foot of the screen.
    final foot = MediaQuery.paddingOf(context).bottom;

    return AnimatedBuilder(
      animation: progress,
      builder: (context, greeting) => Transform.translate(
        offset: Offset(0, -_rise * _markRises.transform(progress.value)),
        child: greeting,
      ),
      child: Column(
        children: [
          const Spacer(),
          SizedBox(height: markSize, child: mark),
          Expanded(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                Dimens.spacing24,
                Dimens.spacing24,
                Dimens.spacing24,
                (foot - _rise).clamp(0, double.infinity),
              ),
              child: LayoutBuilder(
                builder: (context, constraints) => FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.topCenter,
                  child: SizedBox(
                    width: constraints.maxWidth,
                    child: Column(
                      children: [
                        _Appearing(
                          animation: progress,
                          interval: _hiAppears,
                          child: Text(
                            name == null
                                ? l10n.splashHi
                                : l10n.splashHiName(name),
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.headlineMedium?.copyWith(
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                        ),
                        const SizedBox(height: Dimens.spacing8),
                        _Appearing(
                          animation: progress,
                          interval: _readyAppears,
                          child: Text(
                            l10n.splashReady,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.titleLarge?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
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
