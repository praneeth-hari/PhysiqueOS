// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/domain/entity/app_theme_entity.dart';
import 'package:opennutritracker/core/domain/entity/config_entity.dart';
import 'package:opennutritracker/core/domain/entity/intake_type_entity.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/import_workouts_usecase.dart';
import 'package:opennutritracker/core/presentation/main_screen.dart';
import 'package:opennutritracker/core/presentation/widgets/add_item_bottom_sheet.dart';
import 'package:opennutritracker/core/presentation/widgets/home_appbar.dart';
import 'package:opennutritracker/core/presentation/widgets/main_appbar.dart';
import 'package:opennutritracker/core/styles/app_palette.dart';
import 'package:opennutritracker/core/styles/app_theme.dart';
import 'package:opennutritracker/core/utils/hive_db_provider.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/features/activity_detail/presentation/bloc/activity_detail_bloc.dart';
import 'package:opennutritracker/features/diary/diary_page.dart';
import 'package:opennutritracker/features/diary/presentation/bloc/calendar_day_bloc.dart';
import 'package:opennutritracker/features/diary/presentation/bloc/diary_bloc.dart';
import 'package:opennutritracker/features/home/home_page.dart';
import 'package:opennutritracker/features/home/presentation/bloc/home_bloc.dart';
import 'package:opennutritracker/features/meal_detail/presentation/bloc/meal_detail_bloc.dart';
import 'package:opennutritracker/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:opennutritracker/features/profile/profile_page.dart';
import 'package:opennutritracker/features/trends/presentation/bloc/trends_bloc.dart';
import 'package:opennutritracker/features/trends/presentation/trends_page.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/physiqueos/core/store/physique_store.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/workout_repository.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/gym_page.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

import '../../../helpers/test_l10n.dart';
import '../../memory_store.dart';

// The shell is under test, not the pages: each page's bloc stays in its
// loading state, so the real pages mount without any data behind them.

class _HomeBloc extends Fake implements HomeBloc {
  @override
  HomeState get state => HomeLoadingState();
  @override
  Stream<HomeState> get stream => const Stream.empty();
}

class _DiaryBloc extends Fake implements DiaryBloc {
  @override
  DiaryState get state => DiaryLoadingState();
  @override
  Stream<DiaryState> get stream => const Stream.empty();
}

class _TrendsBloc extends Fake implements TrendsBloc {
  @override
  TrendsState get state => const TrendsLoading();
  @override
  Stream<TrendsState> get stream => const Stream.empty();
  @override
  void add(TrendsEvent event) {}
}

class _ProfileBloc extends Fake implements ProfileBloc {
  @override
  ProfileState get state => ProfileLoadingState();
  @override
  Stream<ProfileState> get stream => const Stream.empty();
}

class _CalendarDayBloc extends Fake implements CalendarDayBloc {}

class _MealDetailBloc extends Fake implements MealDetailBloc {}

class _ActivityDetailBloc extends Fake implements ActivityDetailBloc {}

class _NoWorkouts extends Fake implements ImportWorkoutsUsecase {
  @override
  Future<int> importIfDue() async => 0;
}

class _Config extends Fake implements GetConfigUsecase {
  // Only lunch is enabled, so the suggested meal does not depend on the
  // time of day the test runs at.
  @override
  Future<ConfigEntity> getConfig() async => const ConfigEntity(
    true,
    true,
    false,
    AppThemeEntity.system,
    usesImperialFoodUnits: true,
    showActivityTracking: false,
    mealKcalSharesPct: {ConfigEntity.mealKeyLunch: 100},
  );
}

typedef _Tab = ({
  String id,
  Type page,
  String label,
  IconData icon,
  IconData selectedIcon,
});

final List<_Tab> _tabs = [
  (
    id: 'nav-home',
    page: HomePage,
    label: l10nEn.homeLabel,
    icon: Icons.home_outlined,
    selectedIcon: Icons.home_rounded,
  ),
  (
    id: 'nav-diary',
    page: DiaryPage,
    label: physiqueStringsFor(const Locale('en')).mealsTab,
    icon: Icons.book_outlined,
    selectedIcon: Icons.book_rounded,
  ),
  (
    id: 'nav-trends',
    page: TrendsPage,
    label: physiqueStringsFor(const Locale('en')).progress,
    icon: Icons.insights_outlined,
    selectedIcon: Icons.insights_rounded,
  ),
  (
    id: 'nav-you',
    page: ProfilePage,
    label: l10nEn.youLabel,
    icon: Icons.account_circle_outlined,
    selectedIcon: Icons.account_circle_rounded,
  ),
];

// The loading pages spin forever, so pumpAndSettle would never return.
Future<void> _pumpFrames(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

Future<void> _pumpMainScreen(
  WidgetTester tester, {
  double textScale = 1,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(AppPalette.light),
      localizationsDelegates: const [
        S.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: S.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: const MainScreen(),
    ),
  );
  await _pumpFrames(tester);
}

Future<void> _tapId(WidgetTester tester, String id) async {
  await tester.tap(find.bySemanticsIdentifier(id));
  await _pumpFrames(tester);
}

/// Asserts that [selected], and no other tab, is shown and highlighted.
void _expectSelected(WidgetTester tester, _Tab selected) {
  for (final tab in _tabs) {
    final isSelected = tab == selected;
    // An IndexedStack keeps the other pages mounted but offstage, which
    // finders skip by default.
    expect(
      find.byType(tab.page),
      isSelected ? findsOneWidget : findsNothing,
      reason: '${tab.page} while ${selected.id} is selected',
    );

    final item = find.bySemanticsIdentifier(tab.id);
    final color = isSelected
        ? AppPalette.light.accent
        : AppPalette.light.textMuted;
    final icon = tester.widget<Icon>(
      find.descendant(of: item, matching: find.byType(Icon)),
    );
    expect(icon.icon, isSelected ? tab.selectedIcon : tab.icon);
    expect(icon.color, color, reason: '${tab.id} icon');
    final label = tester.widget<Text>(
      find.descendant(of: item, matching: find.text(tab.label)),
    );
    expect(label.style?.color, color, reason: '${tab.id} label');
  }
}

void main() {
  setUp(() {
    locator
      ..registerSingleton<HomeBloc>(_HomeBloc())
      ..registerSingleton<DiaryBloc>(_DiaryBloc())
      ..registerSingleton<TrendsBloc>(_TrendsBloc())
      ..registerSingleton<ProfileBloc>(_ProfileBloc())
      ..registerSingleton<CalendarDayBloc>(_CalendarDayBloc())
      ..registerSingleton<MealDetailBloc>(_MealDetailBloc())
      ..registerSingleton<ActivityDetailBloc>(_ActivityDetailBloc())
      ..registerSingleton<ImportWorkoutsUsecase>(_NoWorkouts())
      ..registerSingleton<GetConfigUsecase>(_Config());
  });

  tearDown(() => locator.reset());

  testWidgets('opens on Home, the only tab shown as selected', (tester) async {
    await _pumpMainScreen(tester);
    _expectSelected(tester, _tabs.first);
    expect(find.byType(HomeAppbar), findsOneWidget);
  });

  testWidgets('each tab shows its page, its app bar and its selected state', (
    tester,
  ) async {
    await _pumpMainScreen(tester);
    for (final tab in _tabs.skip(1)) {
      await _tapId(tester, tab.id);
      _expectSelected(tester, tab);
      expect(find.byType(HomeAppbar), findsNothing);
      expect(
        tester.widget<MainAppbar>(find.byType(MainAppbar)).title,
        tab.label,
      );
    }
    await _tapId(tester, 'nav-home');
    _expectSelected(tester, _tabs.first);
    expect(find.byType(HomeAppbar), findsOneWidget);
  });

  testWidgets('switching tabs keeps every page and its state mounted', (
    tester,
  ) async {
    await _pumpMainScreen(tester);
    List<State> pageStates() => [
      for (final tab in _tabs)
        tester.state(find.byType(tab.page, skipOffstage: false)),
    ];
    final before = pageStates();
    for (final tab in _tabs.reversed) {
      await _tapId(tester, tab.id);
    }
    final after = pageStates();
    for (var i = 0; i < _tabs.length; i++) {
      expect(after[i], same(before[i]), reason: '${_tabs[i].page}');
    }
  });

  testWidgets('the Add button sits centred, between the two pairs of tabs', (
    tester,
  ) async {
    await _pumpMainScreen(tester);
    double x(Finder finder) => tester.getCenter(finder).dx;
    final fab = x(find.byType(FloatingActionButton));
    expect(fab, x(find.byType(MainScreen)));
    expect(x(find.bySemanticsIdentifier('nav-diary')), lessThan(fab));
    expect(x(find.bySemanticsIdentifier('nav-trends')), greaterThan(fab));
  });

  group('with Gym', () {
    setUp(() {
      final hive = MemoryHive();
      locator
        ..registerSingleton<HiveDBProvider>(hive)
        ..registerSingleton<PhysiqueStore>(hive.store)
        ..registerSingleton(WorkoutRepository(hive.store));
    });

    testWidgets('it is the third tab', (tester) async {
      await _pumpMainScreen(tester);
      double x(String id) =>
          tester.getCenter(find.bySemanticsIdentifier(id)).dx;
      final places = [
        for (final id in [
          'nav-home',
          'nav-diary',
          'nav-gym',
          'nav-trends',
          'nav-you',
        ])
          x(id),
      ];
      expect(places, [...places]..sort());
      await _tapId(tester, 'nav-gym');
      expect(find.byType(GymPage), findsOneWidget);
      expect(find.byType(TrendsPage), findsNothing);
      await _tapId(tester, 'nav-trends');
      expect(find.byType(TrendsPage), findsOneWidget);
    });

    for (final (width, scale) in [(320.0, 1.0), (320.0, 2.0), (800.0, 1.0)]) {
      testWidgets('the Add button has its place at $width, text ×$scale', (
        tester,
      ) async {
        tester.view.physicalSize = Size(width, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await _pumpMainScreen(tester, textScale: scale);
        expect(tester.takeException(), isNull);
        final fab = tester.getRect(find.bySemanticsIdentifier('fab-add-item'));
        Rect tab(String id) => tester.getRect(find.bySemanticsIdentifier(id));
        expect(tab('nav-diary').right, lessThan(tab('nav-gym').center.dx));
        expect(tab('nav-you').right, lessThanOrEqualTo(fab.left));
      });
    }
  });

  testWidgets('the Add button opens the add sheet with the user\'s settings, '
      'on every tab, without leaving it', (tester) async {
    await _pumpMainScreen(tester);
    for (final tab in _tabs) {
      await _tapId(tester, tab.id);
      expect(find.byType(AddItemBottomSheet), findsNothing);

      await _tapId(tester, 'fab-add-item');
      final sheet = tester.widget<AddItemBottomSheet>(
        find.byType(AddItemBottomSheet),
      );
      expect(sheet.showActivityTracking, isFalse);
      expect(sheet.usesImperialUnits, isTrue);
      expect(sheet.suggestedType, IntakeTypeEntity.lunch);

      Navigator.of(tester.element(find.byType(AddItemBottomSheet))).pop();
      await _pumpFrames(tester);
      expect(find.byType(AddItemBottomSheet), findsNothing);
      _expectSelected(tester, tab);
    }
  });
}
