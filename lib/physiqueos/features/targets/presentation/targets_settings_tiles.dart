// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:logging/logging.dart';
import 'package:opennutritracker/core/styles/app_palette.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/features/settings/presentation/widgets/settings_rows.dart';
import 'package:opennutritracker/physiqueos/features/diet/domain/diet_service.dart';
import 'package:opennutritracker/physiqueos/features/diet/presentation/diet_screen.dart';
import 'package:opennutritracker/physiqueos/features/targets/data/target_repository.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_profile.dart';
import 'package:opennutritracker/physiqueos/features/targets/presentation/targets_screen.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// The rows of Settings → Goals (seam S4): Targets and Diet first, then
/// [upstream]'s.
///
/// Upstream's kcal adjustment and macro split do nothing once every day has
/// targets that ignore them. Their rows then say so and open Targets. Where
/// PhysiqueOS is not registered (upstream's own tests), nothing changes.
List<Widget> physiqueOSGoalTiles(AppPalette palette, List<Widget> upstream) {
  if (!locator.isRegistered<TargetRepository>()) return upstream;
  return [
    _TargetProfileBuilder(
      builder: (context, profile) => SettingsTile(
        identifier: 'settings-targets',
        palette: palette,
        icon: Icons.track_changes_rounded,
        title: physiqueStringsOf(context).targetsTitle,
        subtitle: profile.followsUpstream
            ? physiqueStringsOf(context).targetsTileCalculated
            : physiqueStringsOf(context).targetsTileCustom,
        showChevron: true,
        onTap: () => TargetsScreen.open(context),
      ),
    ),
    if (locator.isRegistered<DietService>())
      Builder(
        builder: (context) => SettingsTile(
          identifier: 'settings-diet',
          palette: palette,
          icon: Icons.no_food_rounded,
          title: physiqueStringsOf(context).dietTitle,
          subtitle: physiqueStringsOf(context).dietTileSubtitle,
          showChevron: true,
          onTap: () => DietScreen.open(context),
        ),
      ),
    for (final tile in upstream)
      switch (tile) {
        SettingsTile(identifier: 'settings-kcal-adjustment') =>
          _ReplaceableTile(
            tile: tile,
            isUsed: (day) => day.kcal is CalculatedKcal,
          ),
        SettingsTile(identifier: 'settings-macro-split') => _ReplaceableTile(
          tile: tile,
          isUsed: (day) => day.macros is PercentMacros,
        ),
        _ => tile,
      },
  ];
}

class _ReplaceableTile extends StatelessWidget {
  final SettingsTile tile;
  final bool Function(DayTargets day) isUsed;

  const _ReplaceableTile({required this.tile, required this.isUsed});

  @override
  Widget build(BuildContext context) => _TargetProfileBuilder(
    builder: (context, profile) =>
        [profile.standard, ?profile.training, ?profile.rest].any(isUsed)
        ? tile
        : SettingsTile(
            identifier: tile.identifier,
            palette: tile.palette,
            icon: tile.icon,
            title: tile.title,
            subtitle: physiqueStringsOf(context).targetsTileUsed,
            showChevron: true,
            onTap: () => TargetsScreen.open(context),
          ),
  );
}

/// Builds with the active profile's targets. Reads them again whenever
/// Settings rebuilds, which it does on coming back from Targets.
class _TargetProfileBuilder extends StatefulWidget {
  final Widget Function(BuildContext context, TargetProfile profile) builder;

  const _TargetProfileBuilder({required this.builder});

  @override
  State<_TargetProfileBuilder> createState() => _TargetProfileBuilderState();
}

class _TargetProfileBuilderState extends State<_TargetProfileBuilder> {
  static final _log = Logger('TargetsSettingsTiles');

  TargetProfile _profile = const TargetProfile();

  @override
  void initState() {
    super.initState();
    _read();
  }

  @override
  void didUpdateWidget(_TargetProfileBuilder oldWidget) {
    super.didUpdateWidget(oldWidget);
    _read();
  }

  Future<void> _read() async {
    TargetProfile? profile;
    try {
      profile = await locator<TargetRepository>().getProfile();
    } on Object catch (e, stack) {
      // The goals fall back to upstream's too.
      _log.warning('Could not read the targets', e, stack);
    }
    if (mounted) setState(() => _profile = profile ?? const TargetProfile());
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _profile);
}
