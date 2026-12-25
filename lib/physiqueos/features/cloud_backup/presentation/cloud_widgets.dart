// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/physiqueos/features/cloud_backup/data/drive_backups.dart';
import 'package:opennutritracker/physiqueos/features/cloud_backup/domain/cloud_backup.dart';
import 'package:opennutritracker/physiqueos/features/cloud_backup/domain/cloud_failure.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

extension CloudProblemText on CloudProblem {
  String text(PhysiqueStrings l10n) => switch (this) {
    CloudProblem.cancelled => l10n.cloudProblemCancelled,
    CloudProblem.offline => l10n.cloudProblemOffline,
    CloudProblem.notSetUp => l10n.cloudProblemNotSetUp,
    CloudProblem.signInAgain => l10n.cloudProblemSignIn,
    CloudProblem.driveFull => l10n.cloudProblemFull,
    CloudProblem.unreadable => l10n.cloudProblemUnreadable,
    CloudProblem.sampleData => l10n.cloudProblemSample,
    CloudProblem.failed => l10n.cloudProblemOther,
  };
}

/// Such as "Today, 14:05", in the phone's own clock.
String cloudWhen(BuildContext context, DateTime at) {
  final l10n = physiqueStringsOf(context);
  final time = MaterialLocalizations.of(context).formatTimeOfDay(
    TimeOfDay.fromDateTime(at),
    alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
  );
  final now = DateTime.now();
  final days = DateTime.utc(
    now.year,
    now.month,
    now.day,
  ).difference(DateTime.utc(at.year, at.month, at.day)).inDays;
  return switch (days) {
    0 => l10n.cloudToday(time),
    1 => l10n.cloudYesterday(time),
    _ => '${DateFormat.yMMMd(l10n.localeName).format(at)}, $time',
  };
}

void tellCloud(ScaffoldMessengerState messenger, String text) => messenger
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(text)));

/// Runs [work], and says so if it fails. Null then.
Future<T?> cloudOrTell<T extends Object>(
  BuildContext context,
  Future<T> Function() work,
) async {
  final messenger = ScaffoldMessenger.of(context);
  final l10n = physiqueStringsOf(context);
  try {
    return await work();
  } on CloudFailure catch (e) {
    tellCloud(messenger, e.problem.text(l10n));
    return null;
  }
}

/// Lets the user choose one of [backups], newest first.
Future<DriveBackup?> chooseBackup(
  BuildContext context,
  CloudBackup cloud,
  List<DriveBackup> backups, {
  bool isFound = false,
}) => showModalBottomSheet<DriveBackup>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (context) {
    final l10n = physiqueStringsOf(context);
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: Dimens.spacing24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Dimens.spacing24,
              0,
              Dimens.spacing24,
              Dimens.spacing8,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: Dimens.spacing4,
              children: [
                Text(
                  isFound ? l10n.cloudFound : l10n.cloudChoose,
                  style: theme.textTheme.titleLarge,
                ),
                if (isFound)
                  Text(
                    l10n.cloudFoundText,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
          for (final (index, backup) in backups.indexed)
            Semantics(
              identifier: 'cloud-backup-${index + 1}',
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: Dimens.spacing24,
                ),
                leading: const Icon(Icons.cloud_done_rounded),
                title: Text(cloudWhen(context, backup.savedAt)),
                subtitle: Text(
                  cloud.isFromHere(backup)
                      ? l10n.cloudFromHere
                      : l10n.cloudFromElsewhere,
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.pop(context, backup),
              ),
            ),
        ],
      ),
    );
  },
);

/// Asks [text] with a button to go on.
Future<bool> askCloud(
  BuildContext context, {
  required String title,
  required String text,
  required String button,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(text),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          Semantics(
            identifier: 'cloud-ok',
            child: TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(button),
            ),
          ),
        ],
      ),
    ) ??
    false;

/// Google's button as its branding rules want it: their colours, their words
/// and the unchanged logo.
class GoogleButton extends StatelessWidget {
  final String id;
  final String label;
  final bool isBusy;
  final VoidCallback? onPressed;

  const GoogleButton({
    super.key,
    required this.id,
    required this.label,
    this.isBusy = false,
    required this.onPressed,
  });

  static const _ink = Color(0xFF1F1F1F);

  /// Google's own drawing of its logo.
  static const _logo =
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 48 48">'
      '<path fill="#EA4335" d="M24 9.5c3.54 0 6.71 1.22 9.21 3.6l6.85-6.85C35'
      '.9 2.38 30.47 0 24 0 14.62 0 6.51 5.38 2.56 13.22l7.98 6.19C12.43 13.72'
      ' 17.74 9.5 24 9.5z"/>'
      '<path fill="#4285F4" d="M46.98 24.55c0-1.57-.15-3.09-.38-4.55H24v9.02h1'
      '2.94c-.58 2.96-2.26 5.48-4.78 7.18l7.73 6c4.51-4.18 7.09-10.36 7.09-17.'
      '65z"/>'
      '<path fill="#FBBC05" d="M10.53 28.59c-.48-1.45-.76-2.99-.76-4.59s.27-3.'
      '14.76-4.59l-7.98-6.19C.92 16.46 0 20.12 0 24c0 3.88.92 7.54 2.56 10.78l'
      '7.97-6.19z"/>'
      '<path fill="#34A853" d="M24 48c6.48 0 11.93-2.13 15.89-5.81l-7.73-6c-2.'
      '15 1.45-4.92 2.3-8.16 2.3-6.26 0-11.57-4.22-13.47-9.91l-7.98 6.19C6.51 '
      '42.62 14.62 48 24 48z"/>'
      '</svg>';

  @override
  Widget build(BuildContext context) => Semantics(
    identifier: id,
    child: FilledButton(
      onPressed: isBusy ? null : onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: _ink,
        disabledBackgroundColor: const Color(0xFFC9CACD),
        disabledForegroundColor: _ink,
        side: const BorderSide(color: Color(0xFF747775)),
        minimumSize: const Size.fromHeight(52),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: Dimens.spacing12,
        children: [
          if (isBusy)
            const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2, color: _ink),
            )
          else
            ExcludeSemantics(child: SvgPicture.string(_logo, width: 20)),
          Flexible(child: Text(label, textAlign: TextAlign.center)),
        ],
      ),
    ),
  );
}
