// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:uuid/uuid.dart';

/// Never changes: ids made from it are stored on users' phones.
const _namespace = '0f9d1b64-7a0e-5b8c-9d52-5d6f3a1c8e27';

/// A stable id (UUID v5) for what [content] names within [kind]: the same
/// input always gives the same id.
String physiqueId(String kind, String content) =>
    const Uuid().v5(_namespace, '$kind:$content');
