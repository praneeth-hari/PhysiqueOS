// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/physiqueos/core/presentation/save_or_tell.dart';
import 'package:opennutritracker/physiqueos/features/diet/domain/diet_service.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// Settings → Diet.
class DietScreen extends StatelessWidget {
  const DietScreen({super.key});

  static Future<void> open(BuildContext context) => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => const DietScreen()));

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    final text = Theme.of(context).textTheme;
    final diet = locator<DietService>();
    return Scaffold(
      appBar: AppBar(title: Text(l10n.dietTitle)),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: diet,
          builder: (context, _) => ListView(
            children: [
              Semantics(
                identifier: 'diet-avoid-dairy',
                child: SwitchListTile(
                  title: Text(l10n.dietAvoidDairy),
                  subtitle: Text(l10n.dietAvoidDairyHelp),
                  value: diet.avoidsDairy,
                  onChanged: (on) => saveOrTell(
                    context,
                    () => diet.setPreferences(avoidDairy: on),
                  ),
                ),
              ),
              if (diet.avoidsDairy)
                Semantics(
                  identifier: 'diet-hide-dairy',
                  child: SwitchListTile(
                    title: Text(l10n.dietHideDairy),
                    subtitle: Text(l10n.dietHideDairyHelp),
                    value: diet.hidesDairy,
                    onChanged: (on) => saveOrTell(
                      context,
                      () => diet.setPreferences(hideDairy: on),
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(Dimens.spacing16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.dietNoGuarantee, style: text.titleSmall),
                    const SizedBox(height: Dimens.spacing16),
                    Text(l10n.dietHowTitle, style: text.titleSmall),
                    Text(l10n.dietHow),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
