// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:opennutritracker/core/utils/widget/calorie_widget_labels.dart';
import 'package:opennutritracker/core/utils/widget/calorie_widget_snapshot.dart';
import 'package:opennutritracker/core/utils/widget/calorie_widget_writer.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/physiqueos/features/home_widgets/domain/home_widgets.dart';

/// Upstream tells its own widget about every change of the day, a deleted
/// profile and a new language. This tells ours at the same moments.
class PhysiqueCalorieWidgetStore implements CalorieWidgetStore {
  final CalorieWidgetStore _upstream;
  final HomeWidgets _widgets;

  const PhysiqueCalorieWidgetStore(this._upstream, this._widgets);

  @override
  int get generation => _upstream.generation;

  @override
  Future<void> write(
    CalorieWidgetSnapshot snapshot,
    CalorieWidgetLabels labels, {
    int? generation,
  }) async {
    try {
      await _upstream.write(snapshot, labels, generation: generation);
    } finally {
      await _widgets.publish();
    }
  }

  @override
  Future<void> clear() async {
    try {
      await _upstream.clear();
    } finally {
      await _widgets.clear();
    }
  }

  @override
  Future<void> relabel(S s) async {
    try {
      await _upstream.relabel(s);
    } finally {
      await _widgets.publish();
    }
  }
}
