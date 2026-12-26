// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:opennutritracker/core/data/data_source/config_data_source.dart';
import 'package:opennutritracker/core/data/data_source/intake_data_source.dart';
import 'package:opennutritracker/core/data/data_source/recipe_data_source.dart';
import 'package:opennutritracker/core/data/data_source/tracked_day_data_source.dart';
import 'package:opennutritracker/core/data/data_source/user_activity_data_source.dart';
import 'package:opennutritracker/core/data/repository/config_repository.dart';
import 'package:opennutritracker/core/data/repository/intake_repository.dart';
import 'package:opennutritracker/core/data/repository/recipe_repository.dart';
import 'package:opennutritracker/core/data/repository/tracked_day_repository.dart';
import 'package:opennutritracker/core/data/repository/user_activity_repository.dart';
import 'package:opennutritracker/core/domain/entity/intake_type_entity.dart';
import 'package:opennutritracker/core/domain/usecase/delete_intake_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/delete_user_activity_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_intake_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_tracked_day_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_user_activity_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/update_intake_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/update_user_activity_usecase.dart';
import 'package:opennutritracker/physiqueos/features/add_sheet/add_sheet.dart';
import 'package:opennutritracker/core/presentation/widgets/edit_dialog.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/features/add_meal/data/data_sources/sp_food_data_source.dart';
import 'package:opennutritracker/physiqueos/features/indian_food/data/offline_catalog_food_data_source.dart';
import 'package:opennutritracker/features/activity_detail/presentation/bloc/activity_detail_bloc.dart';
import 'package:opennutritracker/features/diary/diary_page.dart';
import 'package:opennutritracker/features/diary/presentation/bloc/calendar_day_bloc.dart';
import 'package:opennutritracker/features/diary/presentation/bloc/diary_bloc.dart';
import 'package:opennutritracker/features/diary/presentation/widgets/diary_table_calendar.dart';
import 'package:opennutritracker/features/home/presentation/widgets/intake_vertical_list.dart';
import 'package:opennutritracker/features/meal_detail/presentation/bloc/meal_detail_bloc.dart';
import 'package:opennutritracker/physiqueos/core/store/physique_store.dart';
import 'package:opennutritracker/physiqueos/features/meal_templates/data/meal_template_repository.dart';
import 'package:opennutritracker/physiqueos/features/meal_templates/domain/log_intakes_usecase.dart';
import 'package:opennutritracker/physiqueos/features/meal_templates/domain/meal_template.dart';
import 'package:opennutritracker/physiqueos/features/photos/data/meal_photo_repository.dart';
import 'package:opennutritracker/physiqueos/features/photos/data/photo_files.dart';
import 'package:opennutritracker/physiqueos/features/photos/domain/meal_photo.dart';
import 'package:opennutritracker/physiqueos/features/plan_import/data/plan_importer.dart';
import 'package:opennutritracker/physiqueos/features/plan_import/domain/plan_draft.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

import '../../../helpers/hive_test_setup.dart';
import '../../../helpers/test_l10n.dart';
import '../../fake_path_provider.dart';
import '../../physique_app.dart';
import '../meal_templates/log_intakes_usecase_test.dart'
    show logIntakes, templateItems;
import '../targets/goal_harness.dart';

final _l10n = physiqueStringsFor(const Locale('en'));

TemplateItem _meal(
  String when,
  IntakeTypeEntity type,
  String food,
  double kcal,
) => PlanImporter.itemOf(
  MealDraft(
    when: when,
    type: type,
    food: food,
    kcal: kcal,
    protein: 30,
    carbs: 50,
    fat: 10,
  ),
);

final _plan = [
  _meal('8:00 am', IntakeTypeEntity.breakfast, 'Porridge', 500),
  _meal('11:00 am', IntakeTypeEntity.snack, 'Apple', 80),
  _meal('1:00 pm', IntakeTypeEntity.lunch, 'Chicken with rice', 700),
  _meal('9:00 pm', IntakeTypeEntity.snack, 'Yoghurt', 150),
];

/// The Diary's real blocs over the harness' storage.
void registerDiary(GoalHarness h) {
  final config = ConfigRepository(ConfigDataSource(h.db));
  final getConfig = GetConfigUsecase(config);
  final intakes = IntakeRepository(IntakeDataSource(h.db));
  final activities = UserActivityRepository(UserActivityDataSource(h.db));
  final getDay = GetTrackedDayUsecase(
    TrackedDayRepository(TrackedDayDataSource(h.db)),
  );
  final getIntake = GetIntakeUsecase(
    intakes,
    RecipeRepository(RecipeDataSource(h.db)),
  );
  locator
    ..allowReassignment = true
    ..registerSingleton<PhysiqueStore>(h.store)
    ..registerSingleton(MealTemplateRepository(h.store))
    ..registerSingleton<LogIntakesUsecase>(logIntakes(h))
    ..registerSingleton<GetIntakeUsecase>(getIntake)
    ..registerSingleton<MealDetailBloc>(h.mealDetailBloc)
    ..registerSingleton<ActivityDetailBloc>(h.activityDetailBloc)
    ..registerSingleton<DiaryBloc>(DiaryBloc(getDay, getConfig, getIntake))
    ..registerSingleton<CalendarDayBloc>(
      CalendarDayBloc(
        GetUserActivityUsecase(activities),
        getIntake,
        DeleteIntakeUsecase(intakes),
        DeleteUserActivityUsecase(activities, config),
        getDay,
        h.addTrackedDay,
        UpdateIntakeUsecase(intakes),
        UpdateUserActivityUsecase(activities, h.getUser),
        getConfig,
        h.addConfig,
      ),
    );
}

void main() {
  final today = GoalHarness.day;
  late GoalHarness h;

  setUpAll(registerHiveAdaptersOnce);

  Future<void> show(
    WidgetTester tester, {
    List<TemplateItem> plan = const [],
    Future<void> Function()? arrange,
    Locale locale = const Locale('en'),
    double textScale = 1,
    Size size = const Size(420, 2400),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      h = await GoalHarness.create(physiqueOS: true);
      await h.targets.recordCutOverDay(noLaterThan: DateTime(2026, 10));
      h.registerForScreens();
      registerDiary(h);
      if (plan.isNotEmpty) {
        await locator<MealTemplateRepository>().save(
          MealTemplate(
            id: PlanImporter.dayTemplateId,
            name: 'Whole day',
            isDay: true,
            items: plan,
          ),
        );
      }
      await arrange?.call();
    });
    addTearDown(
      () => tester.runAsync(() async {
        await locator<DiaryBloc>().close();
        await locator<CalendarDayBloc>().close();
        await h.dispose();
      }),
    );
    await tester.pumpWidget(
      physiqueApp(
        const Scaffold(body: DiaryPage()),
        locale: locale,
        textScale: textScale,
      ),
    );
    await settleStorage(tester);
    await settleStorage(tester);
  }

  Future<void> log(List<TemplateItem> items, {DateTime? on}) => logIntakes(
    h,
  ).logItems(items, day: on ?? today, operationId: '${on ?? today}');

  Finder inEaten(String text) => find.descendant(
    of: find.bySemanticsIdentifier('diary-eaten'),
    matching: find.text(text),
  );

  testWidgets('the plan in time order, and its next meal is logged', (
    tester,
  ) async {
    await show(tester, plan: _plan, arrange: () => log([_plan[0]]));

    final tops = [
      for (final food in ['Porridge', 'Apple', 'Chicken with rice', 'Yoghurt'])
        tester.getTopLeft(find.text(food)).dy,
    ];
    expect(tops, [...tops]..sort());
    expect(find.text('11:00 am'), findsOneWidget);
    await tester.tap(find.text('Yoghurt'));
    await tester.pump();
    expect(tester.widget<Text>(find.text('Yoghurt')).maxLines, isNull);
    expect(find.text('80 kcal, 30 g protein'), findsOneWidget);
    // Only the next meal has the green button.
    expect(find.widgetWithText(FilledButton, _l10n.diaryLog), findsOneWidget);
    expect(find.bySemanticsIdentifier('diary-entry-1-log'), findsNothing);
    expect(inEaten('500'), findsOneWidget);

    await tester.tapId('diary-entry-2-log');
    await settleStorage(tester);

    expect(h.db.intakeBox.values.map((i) => i.meal.name), [
      'Porridge',
      'Apple',
    ]);
    expect(h.db.intakeBox.values.last.type.name, 'snack');
    expect(inEaten('580'), findsOneWidget);
    expect(find.bySemanticsIdentifier('diary-entry-2-log'), findsNothing);
    expect(
      find.descendant(
        of: find.bySemanticsIdentifier('diary-entry-3-log'),
        matching: find.byType(FilledButton),
      ),
      findsOneWidget,
    );
  });

  testWidgets('only a picture of the user is shown, and opens large', (
    tester,
  ) async {
    await tester.runAsync(useTemporaryAppFolder);
    await show(
      tester,
      plan: _plan,
      arrange: () async {
        final photos = MealPhotoRepository(
          h.store,
          PhotoFiles(encode: (path) => File(path).readAsBytes()),
        );
        locator.registerSingleton(photos);
        await photos.add(
          MealPhoto(
            id: 'mine',
            day: today,
            meal: _plan[1].meal.code ?? _plan[1].meal.name,
            name: 'Apple',
          ),
          'assets/physiqueos/body/front.webp',
        );
      },
    );
    // Not the chicken with rice, which had one of ours.
    expect(find.byType(Image), findsOneWidget);
    expect(find.bySemanticsIdentifier('diary-entry-3-picture'), findsNothing);

    await tester.tapId('diary-entry-2-picture');
    expect(find.byType(InteractiveViewer), findsOneWidget);
    await tester.tapId('meal-photo-delete');
    await tester.tapId('physique-confirm-delete');
    await settleStorage(tester);
    expect(find.bySemanticsIdentifier('diary-entry-2-picture'), findsNothing);
  });

  testWidgets('a meal takes several pictures, to look through', (tester) async {
    await tester.runAsync(useTemporaryAppFolder);
    final before = ImagePickerPlatform.instance;
    ImagePickerPlatform.instance = _Gallery();
    addTearDown(() => ImagePickerPlatform.instance = before);
    await show(
      tester,
      plan: _plan,
      arrange: () async {
        final photos = MealPhotoRepository(
          h.store,
          PhotoFiles(encode: (path) => File(path).readAsBytes()),
        );
        locator.registerSingleton(photos);
      },
    );

    await tester.tapId('diary-entry-2-edit');
    await tester.tapId('diary-edit-picture');
    await tester.tapId('photos-gallery');
    // Each picture is several reads and writes.
    for (var i = 0; i < 5; i++) {
      await settleStorage(tester);
    }
    await settleStorage(tester);

    // The sheet stays open and shows both.
    expect(find.bySemanticsIdentifier('diary-edit-photo-1'), findsOneWidget);
    expect(find.bySemanticsIdentifier('diary-edit-photo-2'), findsOneWidget);

    await tester.tapId('diary-edit-photo-1');
    expect(find.text('1 / 2'), findsOneWidget);
    await tester.drag(find.byType(PageView), const Offset(-600, 0));
    await tester.pumpAndSettle();
    expect(find.text('2 / 2'), findsOneWidget);

    await tester.tapId('meal-photo-delete');
    await tester.tapId('physique-confirm-delete');
    await settleStorage(tester);
    expect(find.text('2 / 2'), findsNothing);
    expect(find.byType(InteractiveViewer), findsOneWidget);

    await tester.pageBack();
    await settleStorage(tester);
    expect(find.bySemanticsIdentifier('diary-edit-photo-1'), findsOneWidget);
    expect(find.bySemanticsIdentifier('diary-edit-photo-2'), findsNothing);

    // Windows does not delete a folder while a picture is still being read.
    for (var i = 0; i < 5; i++) {
      await settleStorage(tester);
    }
  });

  testWidgets('without a plan the food is listed with its meal', (
    tester,
  ) async {
    await show(tester, arrange: () => log(templateItems));
    expect(find.textContaining('Breakfast, 570 kcal'), findsOneWidget);
    expect(find.textContaining('Lunch, 760 kcal'), findsOneWidget);
  });

  testWidgets('an empty day says so, and claims no goals', (tester) async {
    await show(tester);
    expect(find.text(_l10n.diaryEmpty), findsOneWidget);
    expect(inEaten('0'), findsOneWidget);
    expect(inEaten('0 g'), findsNWidgets(3));

    await tester.tapId('diary-add');
    expect(find.byType(AddSheet), findsOneWidget);
  });

  testWidgets('a logged food is deleted with a long press', (tester) async {
    await show(tester, plan: _plan, arrange: () => log([_plan[0]]));
    await tester.longPress(find.text('Porridge'));
    await settleStorage(tester);
    await tester.tap(find.text(l10nEn.dialogOKLabel));
    await settleStorage(tester);
    await settleStorage(tester);
    expect(h.db.intakeBox.values, isEmpty);
    // Back to a meal of the plan.
    expect(find.bySemanticsIdentifier('diary-entry-1-log'), findsOneWidget);
  });

  group('a meal is edited', () {
    final bowl = _meal(
      '8:00 am',
      IntakeTypeEntity.breakfast,
      'Bowl: 100 g oats, 1 banana + 20 g dragon dust',
      800,
    );
    final plan = [bowl, ..._plan.skip(1)];

    Future<void> open(WidgetTester tester, int entry) async {
      locator.registerSingleton<SpFoodDataSource>(
        OfflineCatalogFoodDataSource(
          loadCatalog: () async => File(offlineCatalogAsset).readAsStringSync(),
        ),
      );
      await tester.tapId('diary-entry-$entry-edit');
      await settleStorage(tester);
    }

    testWidgets('without what was not eaten, and then again', (tester) async {
      await show(tester, plan: plan);
      await open(tester, 1);
      await tester.tapId('diary-edit-part-1');
      expect(find.text(_l10n.diaryEditTakenOff), findsOneWidget);
      await tester.tapId('diary-edit-save');
      await settleStorage(tester);

      final eaten = h.db.intakeBox.values.single;
      expect(eaten.meal.name, 'Bowl: 1 banana, 20 g dragon dust');
      final oats =
          (jsonDecode(File(offlineCatalogAsset).readAsStringSync())['foods']
                  as List)
              .singleWhere((food) => food['name'] == 'Oats, raw');
      expect(
        eaten.meal.nutriments.energyKcal100,
        closeTo(800 - (oats['energy_kcal_100'] as num), 0.01),
      );
      // It still fills its place in the plan.
      expect(find.bySemanticsIdentifier('diary-entry-1-log'), findsNothing);
      expect(find.bySemanticsIdentifier('diary-entry-5'), findsNothing);

      await open(tester, 1);
      await tester.tapId('diary-edit-part-1');
      await tester.tapId('diary-edit-save');
      await settleStorage(tester);
      final whole = h.db.intakeBox.values.single;
      expect(whole.meal.name, bowl.meal.name);
      expect(whole.meal.nutriments.energyKcal100, 800);
      expect(inEaten('800'), findsOneWidget);
    });

    testWidgets('in another amount, with more added, and then again', (
      tester,
    ) async {
      await show(tester, plan: plan);
      await open(tester, 1);
      await tester.tapId('diary-edit-amount-1');
      await tester.enterId('physique-text-input', '150');
      await tester.tapId('physique-text-ok');
      await tester.tapId('diary-edit-add');
      await tester.enterId('diary-extra-search', 'oats raw');
      await tester.tap(find.text('Oats · raw'));
      await settleStorage(tester);
      await tester.enterId('physique-text-input', '50');
      await tester.tapId('physique-text-ok');
      await tester.tapId('diary-edit-save');
      await settleStorage(tester);

      final oats =
          (jsonDecode(File(offlineCatalogAsset).readAsStringSync())['foods']
                  as List)
              .singleWhere((food) => food['name'] == 'Oats, raw');
      final per100 = oats['energy_kcal_100'] as num;
      final eaten = h.db.intakeBox.values.single;
      expect(
        eaten.meal.name,
        'Bowl: 150 g oats, 1 banana, 20 g dragon dust, 50 g Oats · raw',
      );
      expect(eaten.meal.nutriments.energyKcal100, closeTo(800 + per100, 0.01));

      // Both are there to change back.
      await open(tester, 1);
      expect(find.text('150 g oats'), findsOneWidget);
      expect(find.text('50 g Oats · raw'), findsOneWidget);
      await tester.tapId('diary-edit-extra-1');
      await tester.tapId('diary-edit-amount-1');
      await tester.enterId('physique-text-input', '100');
      await tester.tapId('physique-text-ok');
      await tester.tapId('diary-edit-save');
      await settleStorage(tester);
      final whole = h.db.intakeBox.values.single;
      expect(whole.meal.name, bowl.meal.name);
      expect(whole.meal.nutriments.energyKcal100, 800);
    });

    testWidgets('and says what it cannot take off', (tester) async {
      await show(tester, plan: plan);
      await open(tester, 1);
      await tester.tapId('diary-edit-part-3');
      expect(
        find.text(_l10n.diaryEditStillCounted('20 g dragon dust')),
        findsOneWidget,
      );
      await tester.tapId('diary-edit-calories');
      await tester.enterId('physique-text-input', '700');
      await tester.tapId('physique-text-ok');
      await tester.tapId('diary-edit-save');
      await settleStorage(tester);
      expect(inEaten('700'), findsOneWidget);
    });

    testWidgets('and asks before that is lost', (tester) async {
      await show(tester, plan: plan);
      Finder title() => find.text(_l10n.diaryEditTitle);
      Finder question() => find.text(l10nEn.discardChangesTitle);
      Future<void> swipe() async {
        await tester.fling(title(), const Offset(0, 300), 1500);
        await tester.pumpAndSettle();
      }

      // Nothing to lose.
      await open(tester, 1);
      await swipe();
      expect(title(), findsNothing);

      await tester.tapId('diary-entry-1-edit');
      await settleStorage(tester);
      await tester.tapId('diary-edit-part-1');
      for (final leave in [
        swipe,
        () => tester.tapId('add-close'),
        () => tester.binding.handlePopRoute(),
        () => tester.tapAt(const Offset(200, 5)),
      ]) {
        await leave();
        await tester.pumpAndSettle();
        expect(question(), findsOneWidget);
        await tester.tap(find.text(l10nEn.dialogCancelLabel));
        await tester.pumpAndSettle();
        expect(find.text(_l10n.diaryEditTakenOff), findsOneWidget);
      }

      await swipe();
      await tester.tapId('physique-confirm-discard');
      await tester.pumpAndSettle();
      expect(title(), findsNothing);
      expect(h.db.intakeBox.values, isEmpty);
    });

    testWidgets('nothing eaten cannot be saved', (tester) async {
      await show(tester, plan: plan);
      await open(tester, 1);
      for (final part in [1, 2, 3]) {
        await tester.tapId('diary-edit-part-$part');
      }
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, _l10n.diaryEditLog),
            )
            .onPressed,
        isNull,
      );
    });

    testWidgets('or removed from the day and put back', (tester) async {
      await show(tester, plan: plan, arrange: () => log([bowl]));
      await open(tester, 2);
      await tester.tapId('diary-edit-remove');
      await settleStorage(tester);
      expect(find.text('Apple'), findsNothing);

      // A logged one does not come back as planned.
      await open(tester, 1);
      final before = h.db.intakeBox.values.single;
      final tracked = h.eatenOn(today);
      await tester.tapId('diary-edit-remove');
      await settleStorage(tester);
      await settleStorage(tester);
      expect(h.db.intakeBox.values, isEmpty);
      expect(h.eatenOn(today), 0);

      // It comes back as it was, in its place in the plan.
      await tester.tap(find.text(_l10n.undo));
      await settleStorage(tester);
      await settleStorage(tester);
      final after = h.db.intakeBox.values.single;
      expect((after.id, after.dateTime), (before.id, before.dateTime));
      expect(h.eatenOn(today), tracked);
      expect(find.bySemanticsIdentifier('diary-entry-1-log'), findsNothing);
      expect(find.text(_l10n.diaryPutBack(1)), findsOneWidget);

      await open(tester, 1);
      await tester.tapId('diary-edit-remove');
      await settleStorage(tester);
      await settleStorage(tester);

      await tester.tap(find.text(_l10n.diaryPutBack(2)));
      await settleStorage(tester);
      expect(find.text('Apple'), findsOneWidget);
      expect(find.text(bowl.meal.name!), findsOneWidget);
    });

    testWidgets('another food keeps its nutrients', (tester) async {
      await show(tester, arrange: () => log(templateItems));
      await open(tester, 1);
      expect(find.bySemanticsIdentifier('diary-edit-save'), findsNothing);
      await tester.tapId('diary-edit-amount');
      await settleStorage(tester);
      expect(find.byType(EditDialog), findsOneWidget);

      // Nothing, or nothing eaten, is no amount.
      final ok = find.widgetWithText(TextButton, l10nEn.dialogOKLabel);
      for (final (typed, isAmount) in [
        ('', false),
        ('0', false),
        ('5', true),
      ]) {
        await tester.enterText(find.byType(TextFormField), typed);
        await tester.pump();
        expect(tester.widget<TextButton>(ok).enabled, isAmount, reason: typed);
      }
      await tester.tap(ok);
      await settleStorage(tester);
      await settleStorage(tester);
      expect(h.db.intakeBox.values.map((intake) => intake.amount), contains(5));
    });

    testWidgets('with large text', (tester) async {
      await show(tester, plan: plan, textScale: 2);
      await open(tester, 1);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('another day shows what was eaten, not the plan', (tester) async {
    await show(
      tester,
      plan: _plan,
      arrange: () => log([_plan[2]], on: GoalHarness.yesterday),
    );
    // Wednesday the 14th is today.
    await tester.tapId('diary-day-2');
    await settleStorage(tester);
    expect(locator<CalendarDayBloc>().shownDay, GoalHarness.yesterday);
    expect(find.text('Chicken with rice'), findsOneWidget);
    expect(find.text('1:00 pm'), findsOneWidget);
    expect(find.text('Porridge'), findsNothing);
    expect(find.text(_l10n.diaryLog), findsNothing);

    await tester.tapId('diary-today');
    await settleStorage(tester);
    expect(find.text('Porridge'), findsOneWidget);
    expect(find.bySemanticsIdentifier('diary-today'), findsNothing);
  });

  testWidgets('the week turns, and the month opens on demand', (tester) async {
    await show(tester);
    await tester.fling(
      find.bySemanticsIdentifier('diary-day-4'),
      const Offset(300, 0),
      1000,
    );
    await settleStorage(tester);
    expect(locator<CalendarDayBloc>().shownDay, DateTime(2026, 10, 7));

    expect(find.byType(DiaryTableCalendar), findsNothing);
    await tester.tapId('diary-month');
    expect(find.byType(DiaryTableCalendar), findsOneWidget);
    expect(find.bySemanticsIdentifier('diary-day-4'), findsNothing);
  });

  testWidgets('the details are the lists by meal', (tester) async {
    await show(tester, arrange: () => log(templateItems));
    expect(find.byType(IntakeVerticalList), findsNothing);
    await tester.tapId('diary-details');
    expect(find.byType(IntakeVerticalList), findsNWidgets(4));
    expect(find.bySemanticsIdentifier('intake-section-menu'), findsNWidgets(4));
    expect(find.bySemanticsIdentifier('add-activity-placeholder'), findsOne);
  });

  for (final (name, locale, scale) in [
    ('twice the text size', const Locale('en'), 2.0),
    ('Arabic', const Locale('ar'), 1.0),
  ]) {
    testWidgets('fits a narrow phone with $name', (tester) async {
      await show(
        tester,
        plan: _plan,
        arrange: () => log([_plan[0], ...templateItems]),
        locale: locale,
        textScale: scale,
        size: const Size(320, 3600),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Porridge'), findsOneWidget);
    });
  }
}

/// A gallery where the user chooses two pictures at once.
class _Gallery extends ImagePickerPlatform {
  @override
  Future<List<XFile>> getMultiImageWithOptions({
    MultiImagePickerOptions options = const MultiImagePickerOptions(),
  }) async => [
    XFile('assets/physiqueos/body/front.webp'),
    XFile('assets/physiqueos/body/front.webp'),
  ];
}
