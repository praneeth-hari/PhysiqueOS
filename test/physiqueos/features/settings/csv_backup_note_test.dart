// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/features/diary/presentation/bloc/calendar_day_bloc.dart';
import 'package:opennutritracker/features/diary/presentation/bloc/diary_bloc.dart';
import 'package:opennutritracker/features/home/presentation/bloc/home_bloc.dart';
import 'package:opennutritracker/features/settings/presentation/bloc/export_import_bloc.dart';
import 'package:opennutritracker/features/settings/presentation/widgets/export_import_dialog.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

import '../../physique_app.dart';

class _Backup extends Fake implements ExportImportBloc {
  @override
  ExportImportState get state => ExportImportInitial();

  @override
  Stream<ExportImportState> get stream => const Stream.empty();

  @override
  void add(ExportImportEvent event) {}
}

class _Home extends Fake implements HomeBloc {
  @override
  void add(HomeEvent event) {}
}

class _Diary extends Fake implements DiaryBloc {}

class _Day extends Fake implements CalendarDayBloc {}

void main() {
  testWidgets('choosing CSV says what it leaves out (seam S6), also on a '
      'narrow phone with large text', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(locator.reset);
    locator
      ..registerSingleton<ExportImportBloc>(_Backup())
      ..registerSingleton<HomeBloc>(_Home())
      ..registerSingleton<DiaryBloc>(_Diary())
      ..registerSingleton<CalendarDayBloc>(_Day());
    await tester.pumpWidget(
      physiqueApp(const Scaffold(body: ExportImportDialog()), textScale: 1.5),
    );
    final note = find.textContaining(
      physiqueStringsFor(const Locale('en')).backupCsvNote,
    );
    expect(note, findsNothing);

    await tester.tap(find.text('CSV'));
    await tester.pumpAndSettle();

    expect(note, findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
