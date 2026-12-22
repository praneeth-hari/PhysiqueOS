// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:opennutritracker/core/domain/entity/user_entity.dart';
import 'package:opennutritracker/core/utils/calc/calorie_goal_calc.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/physiqueos/core/store/physique_store.dart';
import 'package:opennutritracker/physiqueos/features/targets/data/target_repository.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_calculator.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_profile.dart';

/// The fourth goal: losing fat and gaining muscle at a steady weight.
///
/// For upstream it is "maintain weight", which is what it asks of the
/// calories, so nothing of upstream's changes. What sets it apart is the
/// protein, given by ordinary targets ([targetsFor]) that the user can see and
/// change. See docs/physiqueos/RECOMPOSITION.md for the evidence.
class Recomposition {
  static const _key = 'recomposition';

  /// Inside the 1.6 to 2.2 g the research points at.
  static const proteinPerKg = 1.8;
  static const fatFraction = 0.25;

  final PhysiqueStore _store;
  final TargetRepository _targets;
  final _isChosen = ValueNotifier(false);

  /// Ticked in onboarding, where nothing is stored before the last page.
  final pickedInOnboarding = ValueNotifier(false);

  Recomposition(this._store, this._targets);

  /// Null where PhysiqueOS is not registered (upstream's own tests).
  static Recomposition? get instance =>
      locator.isRegistered<Recomposition>() ? locator<Recomposition>() : null;

  /// Whether the active profile chose it. Only means something while
  /// upstream's goal is "maintain weight".
  ValueListenable<bool> get isChosen => _isChosen;

  /// Reads the active profile's choice.
  Future<void> load() => _store.run((boxes) async {
    _isChosen.value = boxes.profile.containsKey(_key);
  });

  /// Protein counts for a body mass index of 30 at most: beyond it, a share of
  /// the full weight asks for more than anyone needs.
  static DayTargets targetsFor(UserEntity user) {
    final heightM = user.heightCM / 100;
    final counted = min(user.weightKG, 30 * heightM * heightM);
    final perKg = proteinPerKg * counted / user.weightKG;
    return DayTargets(
      kcal: const CalculatedKcal(),
      macros: BodyWeightMacros(
        proteinPerKg: (perKg * 10).round() / 10,
        fat: const FatPercent(fatFraction),
      ),
    );
  }

  /// [user]'s day with this goal, before activity and any adjustment of the
  /// calories in Settings.
  static BaseTargets previewFor(UserEntity user, {double adjustment = 0}) {
    final kcal = CalorieGoalCalc.getTdee(user) + adjustment;
    final macros = TargetCalculator.bodyWeightMacros(
      targetsFor(user).macros as BodyWeightMacros,
      kcal: kcal,
      weightKg: user.weightKG,
    );
    return BaseTargets(
      kcal: kcal,
      carbs: macros.carbs,
      fat: macros.fat,
      protein: macros.protein,
    );
  }

  /// What onboarding's last page shows, or null for another goal.
  BaseTargets? onboardingPreview(UserEntity? user) =>
      user == null || !pickedInOnboarding.value ? null : previewFor(user);

  /// Whether the user has targets that did not come from [choose].
  Future<bool> hasOwnTargets() async =>
      await _store.run((boxes) async {
        final profile = await _targets.getProfile();
        return profile != null &&
            !profile.followsUpstream &&
            !_isOurs(profile, boxes.profile.get(_key));
      }) ??
      false;

  /// Stores the choice for the active profile, and the targets that go with it
  /// unless the user has their own. False when a profile switch overtook it.
  Future<bool> choose(UserEntity user, {ProfileStamp? startedOn}) async =>
      await _store.run((boxes) async {
        Object? given;
        if (!await hasOwnTargets()) {
          final targets = targetsFor(user);
          final before = await _targets.getProfile();
          await _targets.saveProfile(
            TargetProfile(
              standard: targets,
              schedule: before?.schedule ?? const {},
            ),
          );
          given = targets.toJson();
        }
        await boxes.profile.put(_key, jsonEncode(given));
        return _isChosen.value = true;
      }, startedOn: startedOn) ??
      false;

  /// For another goal: forgets the choice, and takes back the targets that
  /// came with it unless the user has changed them since.
  Future<void> leave({ProfileStamp? startedOn}) => _store.run((boxes) async {
    final stored = boxes.profile.get(_key);
    if (stored == null) return;
    final profile = await _targets.getProfile();
    if (profile != null && _isOurs(profile, stored)) {
      if (profile.schedule.isEmpty) {
        await _targets.deleteProfile();
      } else {
        await _targets.saveProfile(TargetProfile(schedule: profile.schedule));
      }
    }
    await boxes.profile.delete(_key);
    _isChosen.value = false;
  }, startedOn: startedOn);

  /// Seam S14: once onboarding has stored [user].
  Future<void> finishOnboarding(UserEntity user) async {
    if (pickedInOnboarding.value) {
      await choose(user);
    } else {
      await leave();
    }
    pickedInOnboarding.value = false;
  }

  static bool _isOurs(TargetProfile profile, String? stored) =>
      stored != null &&
      profile.training == null &&
      profile.rest == null &&
      jsonEncode(profile.standard) == stored;
}
