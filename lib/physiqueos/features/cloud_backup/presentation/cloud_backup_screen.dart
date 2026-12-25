// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/physiqueos/core/presentation/inset_group.dart';
import 'package:opennutritracker/physiqueos/core/theme/physique_look.dart';
import 'package:opennutritracker/physiqueos/core/theme/physique_theme.dart';
import 'package:opennutritracker/physiqueos/features/cloud_backup/data/drive_backups.dart';
import 'package:opennutritracker/physiqueos/features/cloud_backup/domain/cloud_backup.dart';
import 'package:opennutritracker/physiqueos/features/cloud_backup/domain/cloud_failure.dart';
import 'package:opennutritracker/physiqueos/features/cloud_backup/presentation/cloud_widgets.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

const _blue = Color(0xFF1C76D2);

/// The row on the You page: whether the data is safe, at a glance.
class CloudBackupTile extends StatelessWidget {
  final CloudBackup cloud;

  const CloudBackupTile(this.cloud, {super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: cloud,
    builder: (context, _) {
      final l10n = physiqueStringsOf(context);
      return InsetTile(
        id: 'you-cloud',
        icon: Icons.cloud_rounded,
        color: _blue,
        title: l10n.cloudTitle,
        subtitle: switch (cloud) {
          CloudBackup(isSignedIn: false) => l10n.cloudOff,
          CloudBackup(problem: final problem?) => problem.text(l10n),
          CloudBackup(lastAt: final at?) => l10n.cloudLast(
            cloudWhen(context, at),
          ),
          _ => l10n.cloudNotYet,
        },
        onTap: () => CloudBackupScreen.open(context, cloud),
      );
    },
  );
}

/// Signing in with Google, and the backup in the user's own Drive.
class CloudBackupScreen extends StatefulWidget {
  final CloudBackup cloud;

  const CloudBackupScreen(this.cloud, {super.key});

  static Future<void> open(BuildContext context, CloudBackup cloud) =>
      Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => CloudBackupScreen(cloud)));

  @override
  State<CloudBackupScreen> createState() => _CloudBackupScreenState();
}

class _CloudBackupScreenState extends State<CloudBackupScreen> {
  CloudBackup get _cloud => widget.cloud;

  Future<void> _signIn() async {
    final backups = await cloudOrTell(context, _cloud.signIn);
    if (backups == null || !mounted) return;
    // Data from before comes first: the user most likely signed in for it.
    if (backups.any((backup) => !_cloud.isFromHere(backup)) &&
        _cloud.lastAt == null) {
      final chosen = await chooseBackup(
        context,
        _cloud,
        backups,
        isFound: true,
      );
      if (!mounted) return;
      if (chosen != null && !await _restore(chosen)) return;
      if (!mounted) return;
    }
    await _backUp();
  }

  Future<void> _backUp() async {
    final messenger = ScaffoldMessenger.of(context);
    final text = physiqueStringsOf(context).cloudSavedNow;
    final isDone = await cloudOrTell(context, () async {
      await _cloud.backUp();
      return true;
    });
    if (isDone != null) tellCloud(messenger, text);
  }

  Future<void> _chooseAndRestore() async {
    final backups = await cloudOrTell(context, _cloud.backups);
    if (backups == null || !mounted) return;
    if (backups.isEmpty) {
      tellCloud(
        ScaffoldMessenger.of(context),
        physiqueStringsOf(context).cloudNone,
      );
      return;
    }
    final chosen = await chooseBackup(context, _cloud, backups);
    if (chosen == null || !mounted) return;
    final l10n = physiqueStringsOf(context);
    final isSure = await askCloud(
      context,
      title: l10n.cloudRestoreAsk,
      text: l10n.cloudRestoreAskText(cloudWhen(context, chosen.savedAt)),
      button: l10n.cloudRestoreButton,
    );
    if (isSure && mounted) await _restore(chosen);
  }

  Future<bool> _restore(DriveBackup backup) async {
    final messenger = ScaffoldMessenger.of(context);
    final text = physiqueStringsOf(context).cloudRestored;
    final isDone = await cloudOrTell(context, () async {
      await _cloud.restore(backup);
      return true;
    });
    if (isDone == null) return false;
    tellCloud(messenger, text);
    return true;
  }

  Future<void> _signOut() async {
    final l10n = physiqueStringsOf(context);
    final isSure = await askCloud(
      context,
      title: l10n.cloudSignOut,
      text: l10n.cloudSignOutAsk,
      button: l10n.cloudSignOut,
    );
    if (isSure) await _cloud.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.cloudTitle)),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _cloud,
          builder: (context, _) => ListView(
            padding: const EdgeInsets.only(bottom: Dimens.spacing32),
            children: _cloud.isSignedIn
                ? _signedIn(context, l10n)
                : _signedOut(context, l10n),
          ),
        ),
      ),
    );
  }

  List<Widget> _signedOut(BuildContext context, PhysiqueStrings l10n) => [
    _Hero(
      color: PhysiqueOSColors.water,
      icon: Icons.cloud_upload_rounded,
      title: l10n.cloudHero,
      text: l10n.cloudHeroText,
      children: [
        for (final (icon, text) in [
          (Icons.settings_backup_restore_rounded, l10n.cloudPointRestore),
          (Icons.folder_rounded, l10n.cloudPointFolder),
          (Icons.no_photography_rounded, l10n.cloudPointPhotos),
        ])
          Row(
            spacing: Dimens.spacing12,
            children: [
              Icon(icon, size: 20, color: PhysiqueOSColors.water),
              Expanded(child: Text(text)),
            ],
          ),
        GoogleButton(
          id: 'cloud-sign-in',
          label: l10n.cloudSignIn,
          isBusy: _cloud.isBusy,
          onPressed: _signIn,
        ),
      ],
    ),
    _Help(l10n.cloudOptional, isCentered: true),
  ];

  List<Widget> _signedIn(BuildContext context, PhysiqueStrings l10n) {
    final problem = _cloud.problem;
    final lastAt = _cloud.lastAt;
    final (color, icon, title) = switch ((_cloud.isBusy, problem, lastAt)) {
      (true, _, _) => (
        PhysiqueOSColors.water,
        Icons.cloud_sync_rounded,
        l10n.cloudSaving,
      ),
      (_, _?, _) => (
        PhysiqueOSColors.training,
        Icons.cloud_off_rounded,
        l10n.cloudFailed,
      ),
      (_, _, null) => (
        PhysiqueOSColors.water,
        Icons.cloud_upload_rounded,
        l10n.cloudNotYet,
      ),
      _ => (const Color(0xFF3CCB6A), Icons.cloud_done_rounded, l10n.cloudSaved),
    };
    final mustSignIn = problem == CloudProblem.signInAgain;
    return [
      _Hero(
        color: color,
        icon: icon,
        title: title,
        text: [
          if (problem != null && !_cloud.isBusy) problem.text(l10n),
          if (lastAt != null) l10n.cloudLast(cloudWhen(context, lastAt)),
          ?_cloud.email,
        ].join('\n'),
        children: [
          if (mustSignIn)
            GoogleButton(
              id: 'cloud-sign-in',
              label: l10n.cloudSignIn,
              isBusy: _cloud.isBusy,
              onPressed: _signIn,
            )
          else
            Semantics(
              identifier: 'cloud-back-up',
              child: FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                onPressed: _cloud.isBusy ? null : _backUp,
                child: Text(l10n.cloudNow),
              ),
            ),
        ],
      ),
      InsetGroup(
        children: [
          InsetTile(
            id: 'cloud-restore',
            icon: Icons.settings_backup_restore_rounded,
            color: const Color(0xFF26884B),
            title: l10n.cloudRestore,
            onTap: _cloud.isBusy ? null : _chooseAndRestore,
          ),
          InsetSwitch(
            id: 'cloud-meal-pictures',
            icon: Icons.photo_rounded,
            color: const Color(0xFFB0620A),
            title: l10n.cloudMealPictures,
            value: _cloud.withMealPictures,
            onChanged: _cloud.isBusy ? null : _cloud.setWithMealPictures,
          ),
        ],
      ),
      _Help(
        [
          l10n.cloudHelp,
          if (_cloud.withMealPictures) l10n.cloudHelpPictures,
          l10n.cloudPointPhotos,
        ].join('\n\n'),
      ),
      InsetGroup(
        children: [
          InsetTile(
            id: 'cloud-sign-out',
            icon: Icons.logout_rounded,
            color: const Color(0xFF6A6D76),
            title: l10n.cloudSignOut,
            onTap: _cloud.isBusy ? null : _signOut,
          ),
        ],
      ),
    ];
  }
}

/// The card on top, lit in the colour of how things stand.
class _Hero extends StatelessWidget {
  final Color color;
  final IconData icon;
  final String title;
  final String text;
  final List<Widget> children;

  const _Hero({
    required this.color,
    required this.icon,
    required this.title,
    required this.text,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.fromLTRB(
        Dimens.spacing16,
        Dimens.spacing16,
        Dimens.spacing16,
        0,
      ),
      padding: const EdgeInsets.all(Dimens.spacing24),
      decoration: glowCard(color),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Dimens.spacing16,
        children: [
          Icon(icon, size: 56, color: color),
          Semantics(
            liveRegion: true,
            child: Column(
              spacing: Dimens.spacing8,
              children: [
                Text(
                  title,
                  style: theme.textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),
                Text(
                  text,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    height: 1.45,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          ...children,
        ],
      ),
    );
  }
}

class _Help extends StatelessWidget {
  final String text;
  final bool isCentered;

  const _Help(this.text, {this.isCentered = false});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Dimens.spacing24,
        Dimens.spacing12,
        Dimens.spacing24,
        0,
      ),
      child: Text(
        text,
        textAlign: isCentered ? TextAlign.center : null,
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
