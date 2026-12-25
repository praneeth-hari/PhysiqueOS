// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/data/data_source/weight_log_data_source.dart';
import 'package:opennutritracker/core/data/repository/config_repository.dart';
import 'package:opennutritracker/core/data/repository/user_repository.dart';
import 'package:opennutritracker/core/data/repository/weight_log_repository.dart';
import 'package:opennutritracker/core/data/data_source/user_data_source.dart';
import 'package:opennutritracker/core/domain/entity/user_entity.dart';
import 'package:opennutritracker/core/domain/entity/weight_log_entity.dart';
import 'package:opennutritracker/core/domain/usecase/add_weight_log_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/delete_weight_log_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_weight_log_usecase.dart';
import 'package:opennutritracker/core/utils/extensions.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:opennutritracker/features/profile/presentation/weight_history_screen.dart';

import '../../../helpers/hive_test_setup.dart';
import '../../../helpers/test_l10n.dart';
import '../../physique_app.dart';
import '../targets/goal_harness.dart';

class _Profile extends Fake implements ProfileBloc {
  final updated = <UserEntity>[];

  @override
  Future<void> updateUser(UserEntity userEntity) async =>
      updated.add(userEntity);
}

void main() {
  setUpAll(registerHiveAdaptersOnce);

  late GoalHarness h;
  late _Profile profile;
  late WeightLogRepository log;

  Future<void> show(
    WidgetTester tester, {
    List<WeightLogEntity> entries = const [],
  }) async {
    h = (await tester.runAsync(() => GoalHarness.create(physiqueOS: true)))!;
    addTearDown(h.dispose);
    profile = _Profile();
    locator.registerSingleton<ProfileBloc>(profile);
    log = WeightLogRepository(WeightLogDataSource(h.db));
    await tester.runAsync(() async {
      for (final entry in entries) {
        await log.addEntry(entry);
      }
    });
    await tester.pumpWidget(
      physiqueApp(
        WeightHistoryScreen(
          getUsecase: GetWeightLogUsecase(log),
          addUsecase: AddWeightLogUsecase(
            log,
            UserRepository(UserDataSource(h.db)),
          ),
          deleteUsecase: DeleteWeightLogUsecase(log),
          configRepository: ConfigRepository(h.configDataSource),
          getUserUsecase: h.getUser,
        ),
      ),
    );
    await settleStorage(tester);
  }

  Future<void> enterWeight(WidgetTester tester, String text) async {
    await tester.enterText(
      find.descendant(
        of: find.bySemanticsIdentifier('weight-history-weight-input'),
        matching: find.byType(TextField),
      ),
      text,
    );
    await tester.pump();
  }

  Future<Map<String, double>> stored(WidgetTester tester) async => {
    for (final entry in (await tester.runAsync(log.getAllEntries))!)
      entry.date.toParsedDay(): entry.weightKg,
  };

  testWidgets("today's weight reaches the profile, Home and the day's goal "
      '(seam S12)', (tester) async {
    await show(tester);
    await tester.tapId('weight-history-add');
    await tester.pumpAndSettle();
    await enterWeight(tester, '77');
    await tester.tap(find.text(l10nEn.dialogOKLabel));
    await settleStorage(tester);

    expect(profile.updated.single.weightKG, 77);
  });

  final entry = WeightLogEntity(
    date: DateTime(2026, 9, 3),
    weightKg: 80,
    note: 'Before breakfast',
  );

  testWidgets('a reading can be corrected, not made nothing', (tester) async {
    await show(tester, entries: [entry]);
    await tester.tapId('weight-history-edit-2026-09-03');
    expect(find.text('Before breakfast'), findsOneWidget);
    TextButton ok() =>
        tester.widget(find.widgetWithText(TextButton, l10nEn.dialogOKLabel));
    await enterWeight(tester, '');
    expect(ok().onPressed, isNull);
    await enterWeight(tester, '81.5');
    await tester.tap(find.text(l10nEn.dialogOKLabel));
    await settleStorage(tester);
    expect(await stored(tester), {'2026-09-03': 81.5});
    // The weight of an earlier day is not the one of now.
    expect(profile.updated.single.weightKG, isNot(81.5));
  });

  Future<void> moveToTheFirst(WidgetTester tester) async {
    await tester.tapId('weight-history-edit-2026-09-03');
    await tester.tap(find.byIcon(Icons.event_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1'));
    await tester.tap(find.text('OK').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10nEn.dialogOKLabel));
    await settleStorage(tester);
    expect(await stored(tester), {'2026-09-01': 80});
  }

  testWidgets('a reading moves to another day', (tester) async {
    await show(tester, entries: [entry]);
    await moveToTheFirst(tester);
    expect(find.text('Undo'), findsNothing);
  });

  testWidgets('the reading it takes the place of can be brought back', (
    tester,
  ) async {
    await show(
      tester,
      entries: [
        entry,
        WeightLogEntity(date: DateTime(2026, 9), weightKg: 79),
      ],
    );
    await moveToTheFirst(tester);
    await tester.tap(find.text('Undo'));
    await settleStorage(tester);
    expect(await stored(tester), {'2026-09-01': 79, '2026-09-03': 80});
  });

  group("when today's reading is deleted", () {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    WeightLogEntity daysAgo(int days, double kg) => WeightLogEntity(
      date: DateTime(today.year, today.month, today.day - days),
      weightKg: kg,
    );

    Future<void> delete(
      WidgetTester tester, {
      required double profileKg,
      required List<WeightLogEntity> entries,
    }) async {
      await show(tester, entries: entries);
      await tester.runAsync(() async {
        final users = UserRepository(UserDataSource(h.db));
        final user = await users.getUserData();
        user.weightKG = profileKg;
        await users.updateUserData(user);
      });
      await tester.tapId('weight-history-delete-${today.toParsedDay()}');
      await settleStorage(tester);
    }

    testWidgets('the profile goes back to the one before it', (tester) async {
      await delete(
        tester,
        profileKg: 90,
        entries: [daysAgo(0, 90), daysAgo(2, 78), daysAgo(9, 70)],
      );
      expect(profile.updated.single.weightKG, 78);
      await tester.tap(find.text('Undo'));
      await settleStorage(tester);
      expect((await stored(tester))[today.toParsedDay()], 90);
    });

    testWidgets('a weight set since then stays', (tester) async {
      await delete(
        tester,
        profileKg: 85,
        entries: [daysAgo(0, 90), daysAgo(2, 78)],
      );
      expect(profile.updated, isEmpty);
    });

    testWidgets('with no earlier one the profile stays', (tester) async {
      await delete(tester, profileKg: 90, entries: [daysAgo(0, 90)]);
      expect(profile.updated, isEmpty);
    });
  });

  testWidgets('a deleted reading can be brought back', (tester) async {
    await show(tester, entries: [entry]);
    await tester.tapId('weight-history-delete-2026-09-03');
    await settleStorage(tester);
    expect(await stored(tester), isEmpty);
    await tester.tap(find.text('Undo'));
    await settleStorage(tester);
    expect(await stored(tester), {'2026-09-03': 80});
    expect(find.textContaining('Before breakfast'), findsOneWidget);
  });
}
