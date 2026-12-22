import 'package:flutter/material.dart';
import 'package:opennutritracker/generated/l10n.dart';
// PhysiqueOS seam: B4
import 'package:opennutritracker/physiqueos/core/brand/app_credits.dart';
import 'package:opennutritracker/physiqueos/core/brand/physiqueos_logo.dart';

class AppBannerVersion extends StatelessWidget {
  final String versionNumber;

  const AppBannerVersion({super.key, required this.versionNumber});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // PhysiqueOS seam: B4
        const SizedBox(height: 70, child: PhysiqueOSLogo()),
        Text(
          S.of(context).appTitle,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.w600,
              ),
        ),
        Text(
          S.of(context).appVersionName(versionNumber),
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Theme.of(
                  context,
                ).colorScheme.onSurface.withValues(alpha: 0.7),
              ),
        ),
        // PhysiqueOS seam: B4
        const AppCredits(),
      ],
    );
  }
}
