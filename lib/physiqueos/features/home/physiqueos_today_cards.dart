// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/widgets.dart';

/// Builds the PhysiqueOS cards shown on the Today page, between the calorie
/// dashboard and the meal lists. Spread into the page's `ListView` at seam S3.
///
/// Empty in M2: the Today page still shows exactly upstream's cards (plan R3).
/// A module adds its card here only once its data exists: a workout card (M7a),
/// steps and activity (M7b), a progress snapshot (M8).
List<Widget> physiqueOSTodayCards(BuildContext context) => const <Widget>[];
