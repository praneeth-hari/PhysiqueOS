// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/physiqueos/features/meal_templates/data/meal_template_repository.dart';
import 'package:opennutritracker/physiqueos/features/meal_templates/presentation/meal_templates_screen.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// PhysiqueOS's entries at the end of the Add sheet (seam S8), for [day].
/// None where PhysiqueOS is not registered (upstream's own tests).
List<Widget> physiqueOSAddSheetTiles(BuildContext context, DateTime day) => [
  if (locator.isRegistered<MealTemplateRepository>())
    _tile(
      context,
      id: 'add-item-templates',
      icon: Icons.dynamic_feed_rounded,
      title: physiqueStringsOf(context).templatesTitle,
      subtitle: physiqueStringsOf(context).templatesAddSheetHelp,
      open: (context) => MealTemplatesScreen.open(context, day),
    ),
];

/// Looks like upstream's own rows.
Widget _tile(
  BuildContext context, {
  required String id,
  required IconData icon,
  required String title,
  required String subtitle,
  required void Function(BuildContext context) open,
}) {
  final theme = Theme.of(context);
  return Semantics(
    identifier: id,
    child: ListTile(
      leading: SizedBox(height: double.infinity, child: Icon(icon)),
      title: Text(title, style: theme.textTheme.titleLarge),
      subtitle: Text(
        subtitle,
        style: theme.textTheme.titleMedium?.copyWith(
          color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
        ),
      ),
      onTap: () {
        final navigator = Navigator.of(context)..pop();
        open(navigator.context);
      },
    ),
  );
}
