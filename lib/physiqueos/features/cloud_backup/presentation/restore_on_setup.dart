// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/data/data_source/user_data_source.dart';
import 'package:opennutritracker/core/domain/usecase/add_config_usecase.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/navigation_options.dart';
import 'package:opennutritracker/core/utils/url_const.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/physiqueos/features/cloud_backup/domain/cloud_backup.dart';
import 'package:opennutritracker/physiqueos/features/cloud_backup/presentation/cloud_widgets.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// On the first page of the setup (seam S20): signs in with Google and brings
/// the data of an earlier installation back, which also answers the setup's
/// questions. Nothing where there is no Google sign-in.
class RestoreOnSetup extends StatefulWidget {
  /// Only after the user accepted the privacy policy.
  final bool isAllowed;

  const RestoreOnSetup({super.key, required this.isAllowed});

  @override
  State<RestoreOnSetup> createState() => _RestoreOnSetupState();
}

class _RestoreOnSetupState extends State<RestoreOnSetup> {
  Future<void> _restore(CloudBackup cloud) async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = physiqueStringsOf(context);
    if (!widget.isAllowed) {
      tellCloud(messenger, S.of(context).onboardingBlockedPolicySnack);
      return;
    }
    final backups = await cloudOrTell(context, cloud.signIn);
    if (backups == null || !mounted) return;
    if (backups.isEmpty) {
      tellCloud(messenger, l10n.cloudNone);
      return;
    }
    final chosen = await chooseBackup(context, cloud, backups);
    if (chosen == null || !mounted) return;
    final isComplete = await cloudOrTell(context, () async {
      await cloud.restore(chosen);
      if (!await locator<UserDataSource>().hasUserData()) return false;
      // As upstream's setup does when it is done.
      final config = locator<AddConfigUsecase>();
      await config.setConfigHasAcceptedPolicy(true);
      await config.setConfigPolicyNoticeRevisionSeen(URLConst.policyRevision);
      await config.setConfigIsDemoData(false);
      return true;
    });
    if (isComplete == null) return;
    tellCloud(
      messenger,
      isComplete ? l10n.cloudRestored : l10n.cloudRestoredNoProfile,
    );
    if (!isComplete || !mounted) return;
    await Navigator.of(
      context,
    ).pushNamedAndRemoveUntil(NavigationOptions.mainRoute, (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final cloud = CloudBackup.instance;
    if (cloud == null) return const SizedBox.shrink();
    final l10n = physiqueStringsOf(context);
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: cloud,
      builder: (context, _) => Padding(
        padding: const EdgeInsets.only(bottom: Dimens.spacing24),
        child: Column(
          spacing: Dimens.spacing8,
          children: [
            Opacity(
              opacity: widget.isAllowed ? 1 : 0.5,
              child: GoogleButton(
                id: 'onboarding-restore',
                label: l10n.cloudSetupRestore,
                isBusy: cloud.isBusy,
                onPressed: () => _restore(cloud),
              ),
            ),
            Text(
              l10n.cloudSetupRestoreHelp,
              style: theme.textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
