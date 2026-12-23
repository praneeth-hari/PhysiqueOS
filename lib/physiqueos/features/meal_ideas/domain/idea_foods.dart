// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:opennutritracker/core/domain/entity/intake_type_entity.dart';
import 'package:opennutritracker/physiqueos/features/indian_food/data/offline_catalog_food_data_source.dart';

/// Who eats a food. In the order of `Eats`: a food is for the user whose
/// choice comes no later.
enum FoodKind { meat, egg, vegetarian }

/// What the user can say they have at home. Stored by name: append only.
enum Pantry {
  roti,
  rice,
  dal,
  beans,
  paneer,
  curd,
  milk,
  eggs,
  chicken,
  mutton,
  fish,
  soya,
  idliDosa,
  oats,
  vegetables,
  fruit,
  nuts,
  whey;

  FoodKind get kind => switch (this) {
    chicken || mutton || fish => FoodKind.meat,
    eggs => FoodKind.egg,
    _ => FoodKind.vegetarian,
  };
}

/// How an amount is shown.
enum IdeaUnit { piece, cup, gram, teaspoon, tablespoon, scoop }

/// A food of the offline catalog that ideas are made of. It says only what
/// the catalog does not: all nutrition values come from there.
class IdeaFood {
  final int _number;
  final FoodKind kind;

  /// Null for what every kitchen has.
  final Pantry? pantry;
  final IdeaUnit unit;

  /// Null takes the weight of the catalog's first portion.
  final double? gramsPerUnit;

  const IdeaFood(
    this._number,
    this.pantry,
    this.unit, {
    this.kind = FoodKind.vegetarian,
    this.gramsPerUnit,
  });

  int get id => offlineCatalogMinId + _number;
}

const _roti = IdeaFood(1, Pantry.roti, IdeaUnit.piece);
const _paratha = IdeaFood(2, Pantry.roti, IdeaUnit.piece);
const _idli = IdeaFood(5, Pantry.idliDosa, IdeaUnit.piece);
const _dosa = IdeaFood(6, Pantry.idliDosa, IdeaUnit.piece);
const _upma = IdeaFood(8, null, IdeaUnit.cup);
const _khichdi = IdeaFood(14, Pantry.dal, IdeaUnit.cup);
const _sambar = IdeaFood(16, Pantry.dal, IdeaUnit.cup);
const _palakPaneer = IdeaFood(17, Pantry.paneer, IdeaUnit.cup);
const _chickenCurry = IdeaFood(
  20,
  Pantry.chicken,
  IdeaUnit.cup,
  kind: FoodKind.meat,
);
const _fishCurry = IdeaFood(22, Pantry.fish, IdeaUnit.cup, kind: FoodKind.meat);
const _chickenBiryani = IdeaFood(
  25,
  Pantry.chicken,
  IdeaUnit.cup,
  kind: FoodKind.meat,
);
const _rice = IdeaFood(33, Pantry.rice, IdeaUnit.cup);
const _brownRice = IdeaFood(35, Pantry.rice, IdeaUnit.cup);
const _choleBoiled = IdeaFood(36, Pantry.beans, IdeaUnit.cup);
const _chole = IdeaFood(37, Pantry.beans, IdeaUnit.cup);
const _masoorBoiled = IdeaFood(38, Pantry.dal, IdeaUnit.cup);
const _masoor = IdeaFood(39, Pantry.dal, IdeaUnit.cup);
const _rajma = IdeaFood(41, Pantry.beans, IdeaUnit.cup);
const _lobia = IdeaFood(42, Pantry.beans, IdeaUnit.cup);
const _oatsWithMilk = IdeaFood(45, Pantry.oats, IdeaUnit.cup);
const _milk = IdeaFood(47, Pantry.milk, IdeaUnit.cup);
const _buttermilk = IdeaFood(51, Pantry.curd, IdeaUnit.cup);
const _curd = IdeaFood(53, Pantry.curd, IdeaUnit.cup);
const _greekYogurt = IdeaFood(56, Pantry.curd, IdeaUnit.cup);
const _egg = IdeaFood(68, Pantry.eggs, IdeaUnit.piece, kind: FoodKind.egg);
const _eggWhite = IdeaFood(71, Pantry.eggs, IdeaUnit.piece, kind: FoodKind.egg);
const _omelette = IdeaFood(73, Pantry.eggs, IdeaUnit.piece, kind: FoodKind.egg);
const _chickenBreast = IdeaFood(
  75,
  Pantry.chicken,
  IdeaUnit.gram,
  kind: FoodKind.meat,
  gramsPerUnit: 1,
);
const _mutton = IdeaFood(
  78,
  Pantry.mutton,
  IdeaUnit.gram,
  kind: FoodKind.meat,
  gramsPerUnit: 1,
);
const _tofu = IdeaFood(80, Pantry.soya, IdeaUnit.gram, gramsPerUnit: 1);
const _peanutButter = IdeaFood(81, Pantry.nuts, IdeaUnit.tablespoon);
const _peanuts = IdeaFood(82, Pantry.nuts, IdeaUnit.gram, gramsPerUnit: 1);
const _almonds = IdeaFood(86, Pantry.nuts, IdeaUnit.gram, gramsPerUnit: 1);
const _papaya = IdeaFood(103, Pantry.fruit, IdeaUnit.cup);
const _banana = IdeaFood(104, Pantry.fruit, IdeaUnit.piece);
const _apple = IdeaFood(105, Pantry.fruit, IdeaUnit.piece);
const _orange = IdeaFood(106, Pantry.fruit, IdeaUnit.piece);
const _guava = IdeaFood(116, Pantry.fruit, IdeaUnit.piece);
const _sweetPotato = IdeaFood(124, Pantry.vegetables, IdeaUnit.piece);
const _tomato = IdeaFood(125, Pantry.vegetables, IdeaUnit.piece);
const _cabbage = IdeaFood(135, Pantry.vegetables, IdeaUnit.cup);
const _gobi = IdeaFood(138, Pantry.vegetables, IdeaUnit.cup);
const _palak = IdeaFood(143, Pantry.vegetables, IdeaUnit.cup);
const _beans = IdeaFood(151, Pantry.vegetables, IdeaUnit.cup);
const _peas = IdeaFood(153, Pantry.vegetables, IdeaUnit.cup);
const _corn = IdeaFood(159, Pantry.vegetables, IdeaUnit.cup);
const _toor = IdeaFood(168, Pantry.dal, IdeaUnit.cup);
const _moong = IdeaFood(170, Pantry.dal, IdeaUnit.cup);
const _sprouts = IdeaFood(171, Pantry.dal, IdeaUnit.cup);
const _millet = IdeaFood(190, null, IdeaUnit.cup);
const _oil = IdeaFood(206, null, IdeaUnit.teaspoon, gramsPerUnit: 4.5);
const _rohu = IdeaFood(
  220,
  Pantry.fish,
  IdeaUnit.gram,
  kind: FoodKind.meat,
  gramsPerUnit: 1,
);
const _tuna = IdeaFood(
  224,
  Pantry.fish,
  IdeaUnit.gram,
  kind: FoodKind.meat,
  gramsPerUnit: 1,
);
const _prawns = IdeaFood(
  228,
  Pantry.fish,
  IdeaUnit.gram,
  kind: FoodKind.meat,
  gramsPerUnit: 1,
);
const _whey = IdeaFood(254, Pantry.whey, IdeaUnit.scoop);
const _soyaChunks = IdeaFood(255, Pantry.soya, IdeaUnit.gram, gramsPerUnit: 1);

/// A food of an idea and the amounts it may have. With 0 it can be left out,
/// when it does not fit or the user does not eat it.
typedef IdeaPart = ({IdeaFood food, List<double> amounts});

typedef IdeaRecipe = ({Set<IntakeTypeEntity> meals, List<IdeaPart> parts});

IdeaRecipe _breakfast(List<IdeaPart> parts) =>
    (meals: const {IntakeTypeEntity.breakfast}, parts: parts);
IdeaRecipe _main(List<IdeaPart> parts) => (
  meals: const {IntakeTypeEntity.lunch, IntakeTypeEntity.dinner},
  parts: parts,
);
IdeaRecipe _snack(List<IdeaPart> parts) =>
    (meals: const {IntakeTypeEntity.snack}, parts: parts);

IdeaPart _of(IdeaFood food, List<double> amounts) =>
    (food: food, amounts: amounts);

/// Everyday Indian meals from foods the catalog has. The amounts are what one
/// person eats at a time; what fits the day is chosen from them.
final List<IdeaRecipe> ideaRecipes = [
  _breakfast([
    _of(_idli, [2, 3, 4, 5]),
    _of(_sambar, [0.5, 1]),
    _of(_egg, [0, 1, 2]),
  ]),
  _breakfast([
    _of(_dosa, [1, 2, 3]),
    _of(_sambar, [0.5, 1]),
    _of(_egg, [0, 1, 2]),
  ]),
  _breakfast([
    _of(_upma, [1, 1.5, 2]),
    _of(_curd, [0, 0.5, 1]),
    _of(_egg, [0, 1, 2]),
  ]),
  _breakfast([
    _of(_paratha, [1, 2]),
    _of(_curd, [0.5, 1]),
  ]),
  _breakfast([
    _of(_oatsWithMilk, [1, 1.5, 2]),
    _of(_banana, [0, 1]),
    _of(_whey, [0, 1]),
  ]),
  _breakfast([
    _of(_oatsWithMilk, [1, 1.5]),
    _of(_peanutButter, [1, 2]),
    _of(_apple, [0, 1]),
  ]),
  _breakfast([
    _of(_roti, [1, 2, 3]),
    _of(_omelette, [2, 3, 4]),
  ]),
  _breakfast([
    _of(_egg, [2, 3, 4]),
    _of(_milk, [0, 1]),
    _of(_banana, [0, 1]),
  ]),
  _breakfast([
    _of(_roti, [1, 2, 3]),
    _of(_eggWhite, [3, 4, 6]),
    _of(_egg, [0, 1]),
  ]),
  _breakfast([
    _of(_roti, [1, 2, 3]),
    _of(_tofu, [100, 150, 200]),
    _of(_oil, [1]),
  ]),
  _breakfast([
    _of(_whey, [1]),
    _of(_milk, [1, 1.5]),
    _of(_banana, [1, 2]),
  ]),
  _main([
    _of(_roti, [2, 3, 4]),
    _of(_masoor, [0.5, 1, 1.5]),
    _of(_curd, [0, 0.5, 1]),
  ]),
  _main([
    _of(_rice, [0.5, 1, 1.5, 2]),
    _of(_masoorBoiled, [1, 1.5]),
    _of(_beans, [0, 1]),
  ]),
  _main([
    _of(_rice, [0.5, 1, 1.5, 2]),
    _of(_rajma, [0.5, 1, 1.5]),
    _of(_curd, [0, 0.5, 1]),
  ]),
  _main([
    _of(_roti, [2, 3, 4]),
    _of(_chole, [0.5, 1, 1.5]),
    _of(_curd, [0, 0.5, 1]),
  ]),
  _main([
    _of(_roti, [2, 3, 4]),
    _of(_lobia, [0.5, 1, 1.5]),
    _of(_curd, [0, 0.5, 1]),
  ]),
  _main([
    _of(_khichdi, [1, 1.5, 2]),
    _of(_curd, [0, 0.5, 1]),
  ]),
  _main([
    _of(_roti, [2, 3, 4]),
    _of(_palakPaneer, [1, 1.5]),
    _of(_curd, [0, 0.5, 1]),
  ]),
  _main([
    _of(_rice, [0.5, 1, 1.5]),
    _of(_soyaChunks, [30, 40, 50, 60]),
    _of(_peas, [0, 0.5]),
    _of(_oil, [1, 2]),
  ]),
  _main([
    _of(_roti, [2, 3, 4]),
    _of(_soyaChunks, [30, 40, 50, 60]),
    _of(_oil, [1, 2]),
    _of(_curd, [0, 0.5]),
  ]),
  _main([
    _of(_roti, [2, 3, 4]),
    _of(_tofu, [100, 150, 200]),
    _of(_palak, [0.5, 1]),
    _of(_curd, [0, 0.5]),
  ]),
  _main([
    _of(_roti, [2, 3, 4]),
    _of(_moong, [1, 1.5]),
    _of(_gobi, [0, 1]),
    _of(_oil, [0, 1]),
  ]),
  _main([
    _of(_rice, [0.5, 1, 1.5, 2]),
    _of(_sambar, [1, 1.5]),
    _of(_curd, [0, 0.5, 1]),
    _of(_egg, [0, 2]),
  ]),
  _main([
    _of(_rice, [0.5, 1, 1.5, 2]),
    _of(_toor, [1, 1.5]),
    _of(_cabbage, [0, 1]),
    _of(_oil, [0, 1]),
  ]),
  _main([
    _of(_millet, [1, 1.5]),
    _of(_masoor, [0.5, 1]),
    _of(_curd, [0, 0.5, 1]),
  ]),
  _main([
    _of(_roti, [2, 3, 4]),
    _of(_omelette, [2, 3, 4]),
    _of(_palak, [0, 1]),
  ]),
  _main([
    _of(_roti, [2, 3, 4]),
    _of(_chickenBreast, [100, 150, 200]),
    _of(_palak, [0, 1]),
  ]),
  _main([
    _of(_brownRice, [0.5, 1, 1.5]),
    _of(_chickenBreast, [100, 150, 200]),
    _of(_beans, [0, 1]),
  ]),
  _main([
    _of(_rice, [0.5, 1, 1.5, 2]),
    _of(_chickenCurry, [1, 1.5]),
    _of(_curd, [0, 0.5]),
  ]),
  _main([
    _of(_chickenBiryani, [1, 1.5, 2]),
    _of(_curd, [0, 0.5, 1]),
  ]),
  _main([
    _of(_rice, [0.5, 1, 1.5, 2]),
    _of(_fishCurry, [1, 1.5]),
    _of(_cabbage, [0, 1]),
  ]),
  _main([
    _of(_rice, [0.5, 1, 1.5]),
    _of(_rohu, [100, 150, 200]),
    _of(_masoorBoiled, [0, 0.5, 1]),
  ]),
  _main([
    _of(_rice, [0.5, 1, 1.5]),
    _of(_prawns, [100, 150, 200]),
    _of(_beans, [0, 1]),
    _of(_oil, [1, 2]),
  ]),
  _main([
    _of(_roti, [2, 3, 4]),
    _of(_mutton, [100, 150]),
    _of(_palak, [0, 1]),
  ]),
  _snack([
    _of(_greekYogurt, [0.5, 1]),
    _of(_banana, [0, 1]),
  ]),
  _snack([
    _of(_curd, [0.5, 1]),
    _of(_guava, [0, 1, 2]),
  ]),
  _snack([
    _of(_buttermilk, [1]),
    _of(_peanuts, [0, 20]),
  ]),
  _snack([
    _of(_whey, [1]),
    _of(_milk, [0, 1]),
  ]),
  _snack([
    _of(_egg, [1, 2, 3]),
  ]),
  _snack([
    _of(_eggWhite, [2, 3, 4]),
    _of(_tomato, [0, 1]),
  ]),
  _snack([
    _of(_peanuts, [15, 30]),
    _of(_orange, [0, 1]),
  ]),
  _snack([
    _of(_almonds, [15, 25]),
    _of(_apple, [0, 1]),
  ]),
  _snack([
    _of(_banana, [1]),
    _of(_peanutButter, [1]),
  ]),
  _snack([
    _of(_choleBoiled, [0.5, 1]),
    _of(_tomato, [0, 1]),
  ]),
  _snack([
    _of(_sprouts, [1, 2]),
    _of(_tomato, [1]),
  ]),
  _snack([
    _of(_corn, [0.5, 1]),
  ]),
  _snack([
    _of(_sweetPotato, [1]),
    _of(_curd, [0, 0.5]),
  ]),
  _snack([
    _of(_papaya, [1, 1.5]),
  ]),
  _snack([
    _of(_tuna, [80, 120]),
    _of(_tomato, [0, 1]),
  ]),
];

/// Every food the ideas use.
final Set<IdeaFood> ideaFoods = {
  for (final recipe in ideaRecipes)
    for (final part in recipe.parts) part.food,
};
