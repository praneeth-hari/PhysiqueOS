// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:opennutritracker/core/styles/app_palette.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/physiqueos/features/diet/data/diet_repository.dart';
import 'package:opennutritracker/physiqueos/features/diet/data/off_dairy_data_source.dart';
import 'package:opennutritracker/physiqueos/features/diet/domain/dairy_check.dart';
import 'package:opennutritracker/physiqueos/features/diet/domain/diet_service.dart';
import 'package:opennutritracker/physiqueos/features/diet/presentation/diet_screen.dart';
import 'package:opennutritracker/physiqueos/features/diet/presentation/diet_widgets.dart';
import 'package:opennutritracker/physiqueos/features/targets/data/target_repository.dart';
import 'package:opennutritracker/physiqueos/features/targets/presentation/targets_settings_tiles.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

import '../../memory_store.dart';
import 'diet_service_test.dart' show food;

final _l10n = physiqueStringsFor(const Locale('en'));

void main() {
  late DietService diet;

  tearDown(locator.reset);

  Future<void> settle(WidgetTester tester) async {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pumpAndSettle();
  }

  Future<void> show(
    WidgetTester tester,
    Widget child, {
    bool registered = true,
    bool avoid = true,
  }) async {
    if (registered) {
      final store = MemoryHive().store;
      locator.registerSingleton(TargetRepository(store));
      await tester.runAsync(() async {
        diet = DietService(
          DietRepository(store),
          OffDairyDataSource(
            client: () => MockClient((_) async => throw StateError('offline')),
            userAgent: () async => 'test',
          ),
          () async => const {},
        );
        await diet.setPreferences(avoidDairy: avoid);
      });
      locator.registerSingleton<DietService>(diet);
    }
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: SingleChildScrollView(child: child)),
      ),
    );
    await tester.pumpAndSettle();
  }

  final all = Column(
    children: [
      DietBadge(meal: food('Paneer')),
      const DietFilterChip(),
      const DietFilterNote(),
      DietDetailCard(meal: food('Paneer')),
      DietFiltered(meal: food('Paneer'), child: const Text('row')),
    ],
  );

  testWidgets('without PhysiqueOS only the food itself shows', (tester) async {
    await show(tester, all, registered: false);
    expect(find.byType(Text), findsOneWidget);
    expect(find.text('row'), findsOneWidget);
  });

  testWidgets('nothing shows until the user avoids dairy', (tester) async {
    await show(tester, all, avoid: false);
    expect(find.byType(Text), findsOneWidget);
    expect(find.text('row'), findsOneWidget);
  });

  testWidgets('the badge says what is known, and stays quiet otherwise', (
    tester,
  ) async {
    await show(
      tester,
      Column(
        children: [
          DietBadge(meal: food('Paneer')),
          DietBadge(meal: food('Rice')),
        ],
      ),
    );
    expect(find.byType(Text), findsOneWidget);
    expect(find.text(_l10n.dietContains), findsOneWidget);
  });

  testWidgets('the chip hides foods with dairy and says what it cannot know', (
    tester,
  ) async {
    await show(
      tester,
      Column(
        children: [
          const DietFilterChip(),
          const DietFilterNote(),
          DietFiltered(meal: food('Paneer'), child: const Text('paneer')),
          DietFiltered(meal: food('Rice'), child: const Text('rice')),
        ],
      ),
    );
    expect(find.text('paneer'), findsOneWidget);
    expect(find.text(_l10n.dietHiddenNote), findsNothing);
    expect(find.bySemanticsIdentifier('add-meal-hide-dairy'), findsOneWidget);

    await tester.tap(find.byType(FilterChip));
    await settle(tester);
    expect(find.text('paneer'), findsNothing);
    expect(find.text('rice'), findsOneWidget);
    expect(find.text(_l10n.dietHiddenNote), findsOneWidget);
  });

  testWidgets('the detail card explains, warns and takes a correction', (
    tester,
  ) async {
    final rice = food('Rice');
    await show(tester, DietDetailCard(meal: rice));
    expect(find.text(_l10n.dietUnknown), findsOneWidget);
    expect(find.text(_l10n.dietNoGuarantee), findsOneWidget);

    await tester.tap(find.text(_l10n.dietCorrectContains));
    await settle(tester);
    expect(find.text(_l10n.dietContains), findsOneWidget);
    expect(find.text(_l10n.dietFromUser), findsOneWidget);
    expect(diet.check(rice).source, DairySource.user);

    await tester.tap(find.text(_l10n.dietCorrectAuto));
    await settle(tester);
    expect(find.text(_l10n.dietUnknown), findsOneWidget);
  });

  for (final (name, child) in [('the widgets', all), ('the screen', null)]) {
    testWidgets('$name fit a narrow phone with twice the text size', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await show(tester, child ?? const SizedBox());
      if (child == null) {
        await tester.pumpWidget(const MaterialApp(home: DietScreen()));
        await settle(tester);
        expect(find.byType(Switch), findsWidgets);
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Settings opens the Diet screen, which turns it on', (
    tester,
  ) async {
    await show(
      tester,
      Builder(
        builder: (_) =>
            Column(children: physiqueOSGoalTiles(AppPalette.light, const [])),
      ),
      avoid: false,
    );
    await tester.tap(find.text(_l10n.dietTitle));
    await tester.pumpAndSettle();
    expect(find.byType(DietScreen), findsOneWidget);
    expect(find.text(_l10n.dietNoGuarantee), findsOneWidget);
    expect(find.text(_l10n.dietHideDairy), findsNothing);

    await tester.tap(find.byType(Switch));
    await settle(tester);
    expect(diet.avoidsDairy, isTrue);
    await tester.tap(find.byType(Switch).last);
    await settle(tester);
    expect(diet.hidesDairy, isTrue);
  });
}
