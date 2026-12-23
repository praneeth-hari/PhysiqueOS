// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/domain/entity/profile_entity.dart';
import 'package:opennutritracker/core/domain/usecase/get_profiles_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/update_profile_usecase.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/physiqueos/core/store/physique_store.dart';
import 'package:opennutritracker/physiqueos/features/home/physiqueos_today_cards.dart';

import '../../memory_store.dart';
import '../../physique_app.dart';

class _Profiles extends Fake
    implements GetProfilesUsecase, UpdateProfileUsecase {
  ProfileEntity active;
  _Profiles(this.active);

  @override
  ProfileEntity? getActiveProfile() => active;

  @override
  Future<void> updateProfile(ProfileEntity profile) async => active = profile;
}

ProfileEntity _profile({String id = '1', String name = ''}) => ProfileEntity(
  id: id,
  name: name,
  createdAt: DateTime.utc(2026),
  boxSuffix: id == '1' ? '' : id,
  imagePath: 'picture.webp',
);

void main() {
  late MemoryHive hive;
  late _Profiles profiles;

  setUp(() async {
    await locator.reset();
    hive = MemoryHive();
    profiles = _Profiles(_profile());
    locator
      ..registerSingleton(
        PhysiqueStore(hive, activeBoxSuffix: () => hive.suffix),
      )
      ..registerSingleton<GetProfilesUsecase>(profiles)
      ..registerSingleton<UpdateProfileUsecase>(profiles);
  });
  tearDown(locator.reset);

  Future<void> show(WidgetTester tester, {double textScale = 1}) async {
    await tester.pumpWidget(
      physiqueApp(
        Builder(
          builder: (context) =>
              Scaffold(body: ListView(children: physiqueOSTodayTop(context))),
        ),
        textScale: textScale,
      ),
    );
    await settleStorage(tester);
  }

  final card = find.byType(TextField);

  testWidgets('asks once, and keeps the rest of the profile', (tester) async {
    await show(tester);
    await tester.enterId('home-name-field', '  Hari Praneeth ');
    await tester.tapId('home-name-save');
    await settleStorage(tester);
    expect(profiles.active, _profile(name: 'Hari Praneeth'));
    expect(card, findsNothing);
    expect(find.text('Hi Hari Praneeth!'), findsOneWidget);
  });

  testWidgets('a blank name cannot be saved', (tester) async {
    await show(tester);
    await tester.enterId('home-name-field', '   ');
    await tester.tapId('home-name-save');
    expect(profiles.active.name, isEmpty);
    expect(card, findsOneWidget);
  });

  testWidgets('does not ask who has a name', (tester) async {
    profiles.active = _profile(name: 'Hari');
    await show(tester);
    expect(card, findsNothing);
  });

  testWidgets('"Not now" is kept, for that profile only', (tester) async {
    await show(tester);
    await tester.tapId('home-name-skip');
    expect(card, findsNothing);
    await tester.pumpWidget(const SizedBox());
    await show(tester);
    expect(card, findsNothing);

    await tester.pumpWidget(const SizedBox());
    hive.switchTo('two');
    profiles.active = _profile(id: 'two');
    await show(tester);
    expect(card, findsOneWidget);
  });

  testWidgets('fits a narrow phone with twice the text size', (tester) async {
    tester.view
      ..physicalSize = const Size(320, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await show(tester, textScale: 2);
    expect(card, findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
