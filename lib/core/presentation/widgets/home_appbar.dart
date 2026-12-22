import 'package:flutter/material.dart';
import 'package:opennutritracker/generated/l10n.dart';
// PhysiqueOS seam: B4
import 'package:opennutritracker/physiqueos/core/brand/physiqueos_logo.dart';

class HomeAppbar extends StatelessWidget implements PreferredSizeWidget {
  const HomeAppbar({super.key});

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: Row(
        children: [
          // PhysiqueOS seam: B4
          const SizedBox(width: 40, height: 32, child: PhysiqueOSLogo()),
          Expanded(
            child: RichText(
              text: TextSpan(
                text: S.of(context).appTitle,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}
