// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/styles/app_palette.dart';
import 'package:opennutritracker/features/settings/presentation/widgets/settings_rows.dart';
import 'package:opennutritracker/physiqueos/core/sound/app_sounds.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// The rows PhysiqueOS adds to Settings → Display (seam S4).
List<Widget> physiqueOSDisplayTiles(AppPalette palette) => [
  if (AppSounds.instance case final sounds? when AppSounds.isSupported)
    AppSoundsTile(palette: palette, sounds: sounds),
];

class AppSoundsTile extends StatelessWidget {
  final AppPalette palette;
  final AppSounds sounds;

  const AppSoundsTile({super.key, required this.palette, required this.sounds});

  /// Turning them on is answered with a sound.
  Future<void> _set(bool enabled) async {
    final saved = sounds.setEnabled(enabled);
    sounds.play(AppSound.setDone);
    await saved;
  }

  // Looks like upstream's own switches, which are private to its screen.
  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    final text = Theme.of(context).textTheme;
    return Semantics(
      identifier: 'settings-app-sounds',
      child: ValueListenableBuilder(
        valueListenable: sounds.enabled,
        builder: (context, enabled, _) => SwitchListTile(
          secondary: SettingsIconChip(
            palette: palette,
            icon: Icons.volume_up_rounded,
            color: Theme.of(context).colorScheme.primary,
          ),
          title: Text(
            l10n.settingsAppSounds,
            style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          subtitle: Text(
            l10n.settingsAppSoundsHint,
            style: text.bodyMedium?.copyWith(color: palette.textMuted),
          ),
          value: enabled,
          onChanged: _set,
        ),
      ),
    );
  }
}
