// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/energy_display.dart';
import 'package:opennutritracker/physiqueos/features/diary/domain/extra_food.dart';
import 'package:opennutritracker/physiqueos/features/indian_food/data/offline_catalog_food_data_source.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// Lets the user pick a food of the database, to add to a meal.
Future<ExtraFood?> pickExtraFood(
  BuildContext context,
  OfflineCatalog catalog,
) => showModalBottomSheet<ExtraFood>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  builder: (_) => _ExtraFoodPicker(ExtraFood.allOf(catalog).values.toList()),
);

class _ExtraFoodPicker extends StatefulWidget {
  final List<ExtraFood> foods;

  const _ExtraFoodPicker(this.foods);

  @override
  State<_ExtraFoodPicker> createState() => _ExtraFoodPickerState();
}

class _ExtraFoodPickerState extends State<_ExtraFoodPicker> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final words = _query.toLowerCase().split(RegExp(r'\s+'));
    final found = [
      for (final food in widget.foods)
        if (words.every(food.name.toLowerCase().contains)) food,
    ];
    final size = MediaQuery.sizeOf(context);
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: SizedBox(
        height: (size.height - keyboard) * 0.8,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Dimens.spacing16),
              child: Semantics(
                identifier: 'diary-extra-search',
                child: TextField(
                  autofocus: true,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search_rounded),
                    labelText: physiqueStringsOf(context).diaryEditSearch,
                  ),
                  onChanged: (text) => setState(() => _query = text),
                ),
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: found.length,
                itemBuilder: (context, index) {
                  final food = found[index];
                  return ListTile(
                    title: Text(food.name),
                    subtitle: Text(
                      '${EnergyDisplay.formatWithUnit(context, food.per100.kcal!)}'
                      ' / 100 g',
                    ),
                    onTap: () => Navigator.pop(context, food),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
