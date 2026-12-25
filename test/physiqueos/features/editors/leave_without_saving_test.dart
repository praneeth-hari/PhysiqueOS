// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.
//
// Upstream's editors of a profile, a recipe and a food (seam S22): the stored
// picture changes with Save only, and what was entered is not lost unasked.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/data/data_source/custom_meal_data_source.dart';
import 'package:opennutritracker/core/data/dbo/meal_dbo.dart';
import 'package:opennutritracker/core/data/repository/config_repository.dart';
import 'package:opennutritracker/core/data/repository/favourite_meal_repository.dart';
import 'package:opennutritracker/core/data/repository/intake_repository.dart';
import 'package:opennutritracker/core/data/repository/recipe_repository.dart';
import 'package:opennutritracker/core/domain/entity/app_theme_entity.dart';
import 'package:opennutritracker/core/domain/entity/config_entity.dart';
import 'package:opennutritracker/core/domain/entity/intake_type_entity.dart';
import 'package:opennutritracker/core/domain/entity/profile_entity.dart';
import 'package:opennutritracker/core/domain/entity/recipe_entity.dart';
import 'package:opennutritracker/core/domain/entity/recipe_ingredient_entity.dart';
import 'package:opennutritracker/core/domain/usecase/compute_recipe_nutrition_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/save_recipe_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/update_profile_usecase.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/user_image_storage.dart';
import 'package:opennutritracker/features/add_meal/domain/entity/meal_entity.dart';
import 'package:opennutritracker/features/edit_meal/presentation/bloc/edit_meal_bloc.dart';
import 'package:opennutritracker/features/edit_meal/presentation/edit_meal_screen.dart';
import 'package:opennutritracker/features/profile/presentation/screens/profile_editor_screen.dart';
import 'package:opennutritracker/features/recipes/presentation/bloc/recipe_builder_bloc.dart';
import 'package:opennutritracker/features/recipes/presentation/screens/recipe_builder_screen.dart';

import '../../../helpers/test_l10n.dart';
import '../../fake_path_provider.dart';
import '../../physique_app.dart';
import '../meal_templates/log_intakes_usecase_test.dart' show templateItems;

class _Saved extends Fake
    implements
        UpdateProfileUsecase,
        RecipeRepository,
        CustomMealDataSource,
        ConfigRepository,
        FavouriteMealRepository,
        IntakeRepository {
  /// The picture of what was saved, once something was.
  final pictures = <String?>[];

  @override
  Future<void> updateProfile(ProfileEntity profile) async =>
      pictures.add(profile.imagePath);

  @override
  Future<void> saveRecipe(RecipeEntity recipe) async =>
      pictures.add(recipe.imagePath);

  @override
  Future<void> saveCustomMeal(MealDBO mealDBO, {MealDBO? previous}) async =>
      pictures.add(mealDBO.localImagePath);

  @override
  Future<String?> getCustomMealFormMode() async =>
      CustomMealFormMode.simple.name;

  @override
  Future<void> moveFavourite(MealEntity previous, MealEntity updated) async {}

  @override
  Future<int> moveCustomMealInEveryProfile({
    required String fromMealKey,
    required MealDBO toMeal,
  }) async => 0;
}

class _Config extends Fake implements GetConfigUsecase {
  @override
  Future<ConfigEntity> getConfig() async =>
      const ConfigEntity(true, true, false, AppThemeEntity.system);
}

MealEntity _food(String? picture) {
  final meal = templateItems.first.meal;
  return MealEntity(
    code: 'mine',
    name: 'Poha',
    url: null,
    mealQuantity: null,
    mealUnit: 'g',
    servingQuantity: null,
    servingUnit: 'g',
    servingSize: null,
    nutriments: meal.nutriments,
    source: MealSourceEntity.custom,
    localImagePath: picture,
  );
}

RecipeEntity _recipe(String? picture) => RecipeEntity(
  id: 'mine',
  name: 'Soup',
  description: null,
  ingredients: [
    RecipeIngredientEntity(
      snapshotMeal: templateItems.first.meal,
      amount: 100,
      unit: 'g',
      convertedAmountG: 100,
    ),
  ],
  totalWeightG: 100,
  aggregatedNutrimentsPer100: templateItems.first.meal.nutriments,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
  servingsCount: null,
  imagePath: picture,
);

void main() {
  late Directory folder;
  late _Saved saved;

  for (final (name, kind, picker, page, arguments, saveLabel) in [
    (
      'a profile',
      UserImageKind.profile,
      'profile-image-picker',
      (String? picture) => ProfileEditorScreen(
        profile: ProfileEntity(
          id: 'mine',
          name: 'Hari',
          createdAt: DateTime(2026),
          boxSuffix: '',
          imagePath: picture,
        ),
      ),
      (String? _) => null,
      l10nEn.buttonSaveLabel,
    ),
    (
      'a recipe',
      UserImageKind.recipe,
      'recipe-builder-image-picker',
      (String? _) => const RecipeBuilderScreen(),
      (String? picture) => RecipeBuilderArguments(existing: _recipe(picture)),
      l10nEn.recipeSaveLabel,
    ),
    (
      'a food',
      UserImageKind.meal,
      'edit-meal-image-picker',
      (String? _) => const EditMealScreen(),
      (String? picture) => EditMealScreenArguments(
        DateTime(2026, 10, 14),
        _food(picture),
        IntakeTypeEntity.lunch,
        false,
        editOnly: true,
      ),
      l10nEn.buttonSaveLabel,
    ),
  ]) {
    group(name, () {
      late String stored;

      Map<String, String> files() => {
        for (final file in Directory(
          '${folder.path}/${kind.subdir}',
        ).listSync().cast<File>())
          file.uri.pathSegments.last: file.readAsStringSync(),
      };

      Future<void> open(WidgetTester tester) async {
        tester.view
          ..physicalSize = const Size(1080, 4000)
          ..devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.runAsync(() async {
          folder = await useTemporaryAppFolder();
          final old = await File('${folder.path}/s.jpg').writeAsString('old');
          stored = await UserImageStorage.importFrom(
            kind: kind,
            ownerId: 'mine',
            sourcePath: old.path,
          );
        });
        saved = _Saved();
        final compute = ComputeRecipeNutritionUseCase();
        locator
          ..registerSingleton<UpdateProfileUsecase>(saved)
          ..registerFactory(
            () => RecipeBuilderBloc(compute, SaveRecipeUseCase(saved, compute)),
          )
          ..registerFactory(
            () => EditMealBloc(_Config(), saved, saved, saved, saved),
          );
        addTearDown(locator.reset);
        const channel = MethodChannel('plugins.flutter.io/image_picker');
        final messenger = tester.binding.defaultBinaryMessenger;
        messenger.setMockMethodCallHandler(channel, (_) async {
          final picked = File('${folder.path}/picked.jpg')
            ..writeAsStringSync('new');
          return picked.path;
        });
        addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

        final navigator = GlobalKey<NavigatorState>();
        await tester.pumpWidget(
          physiqueApp(
            Navigator(
              key: navigator,
              onGenerateRoute: (_) => MaterialPageRoute<void>(
                builder: (_) => const Scaffold(body: Text('before')),
              ),
            ),
          ),
        );
        navigator.currentState!.push(
          MaterialPageRoute<void>(
            settings: RouteSettings(arguments: arguments(stored)),
            builder: (_) => page(stored),
          ),
        );
        await settleStorage(tester);
      }

      /// Each step on disk takes as long as it takes.
      Future<void> until(WidgetTester tester, bool Function() isSo) async {
        for (var i = 0; i < 60 && !isSo(); i++) {
          await settleStorage(tester);
        }
        expect(isSo(), isTrue, reason: '${files()}');
        await settleStorage(tester);
      }

      bool isOpen() => find.bySemanticsIdentifier(picker).evaluate().isNotEmpty;

      Future<void> choose(WidgetTester tester, String action) async {
        await tester.tapId(picker);
        await tester.tap(find.text(action));
        await settleStorage(tester);
        if (action == l10nEn.mealImagePickFromGallery) {
          await until(tester, () => files().containsValue('new'));
        }
      }

      Future<void> leave(WidgetTester tester) async {
        await tester.tap(find.byType(BackButton));
        await settleStorage(tester);
      }

      final remove = switch (kind) {
        UserImageKind.profile => l10nEn.profileImageRemove,
        UserImageKind.recipe => l10nEn.recipeImageRemove,
        UserImageKind.meal => l10nEn.mealImageRemove,
      };

      testWidgets('leaves unasked when nothing was changed', (tester) async {
        await open(tester);
        await leave(tester);
        expect(isOpen(), isFalse);
        expect(files(), {'mine.webp': 'old'});
      });

      for (final action in [l10nEn.mealImagePickFromGallery, remove]) {
        testWidgets('keeps its picture without Save: $action', (tester) async {
          await open(tester);
          await choose(tester, action);
          expect(files()['mine.webp'], 'old');
          await leave(tester);
          expect(isOpen(), isTrue);
          await tester.tap(find.text(l10nEn.discardChangesConfirmLabel));
          await until(tester, () => !isOpen() && files().length == 1);
          expect(files(), {'mine.webp': 'old'});
          expect(saved.pictures, isEmpty);
        });
      }

      testWidgets('has the new picture after Save', (tester) async {
        await open(tester);
        await choose(tester, l10nEn.mealImagePickFromGallery);
        await tester.tap(find.text(saveLabel));
        await until(tester, () => !isOpen());
        expect(files(), {'mine.webp': 'new'});
        expect(saved.pictures, [stored]);
      });

      testWidgets('has none after removing it and Save', (tester) async {
        await open(tester);
        await choose(tester, remove);
        await tester.tap(find.text(saveLabel));
        await until(tester, () => !isOpen());
        expect(files(), isEmpty);
        expect(saved.pictures, [null]);
      });
    });
  }
}
