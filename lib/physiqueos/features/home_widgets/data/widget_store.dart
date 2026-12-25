// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:home_widget/home_widget.dart';

/// What the app and the widgets on the phone's home screen share: a few texts
/// by name. Android draws the widgets from it (`PhysiqueWidgets.kt`), also
/// while the app is closed.
abstract interface class WidgetStore {
  Future<String?> read(String name);

  /// Null removes it.
  Future<void> write(String name, String? value);

  /// Has the widgets drawn again.
  Future<void> redraw();

  /// The tap on a widget that started the app, if one did.
  Future<Uri?> launchTap();

  /// Taps while the app runs.
  Stream<Uri> get taps;
}

class HomeWidgetStore implements WidgetStore {
  const HomeWidgetStore();

  /// Draws all widgets, whatever kind they are.
  static const receiver =
      'com.opennutritracker.ont.opennutritracker.PhysiqueWidgetReceiver';

  @override
  Future<String?> read(String name) => HomeWidget.getWidgetData<String>(name);

  @override
  Future<void> write(String name, String? value) =>
      HomeWidget.saveWidgetData<String>(name, value);

  @override
  Future<void> redraw() =>
      HomeWidget.updateWidget(qualifiedAndroidName: receiver);

  @override
  Future<Uri?> launchTap() => HomeWidget.initiallyLaunchedFromHomeWidget();

  @override
  Stream<Uri> get taps =>
      HomeWidget.widgetClicked.where((uri) => uri != null).cast<Uri>();
}
