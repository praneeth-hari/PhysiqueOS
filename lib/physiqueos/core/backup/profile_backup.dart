// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:opennutritracker/core/data/data_source/user_data_source.dart';
import 'package:opennutritracker/core/data/dbo/calories_profile_dbo.dart';
import 'package:opennutritracker/core/data/dbo/user_dbo.dart';
import 'package:opennutritracker/core/data/dbo/user_gender_dbo.dart';
import 'package:opennutritracker/core/data/dbo/user_pal_dbo.dart';
import 'package:opennutritracker/core/data/dbo/user_weight_goal_dbo.dart';
import 'package:opennutritracker/core/data/repository/config_repository.dart';
import 'package:opennutritracker/core/domain/entity/body_weight_unit_entity.dart';
import 'package:opennutritracker/physiqueos/core/backup/backup_contributor.dart';

/// The user's birthday, height, weight, goal and units in the backup to Google
/// Drive, so a new installation need not ask for them again. The name and the
/// picture stay out.
///
/// An import only fills them in where there are none: what the user set on this
/// phone is newer than any backup.
class ProfileBackupContributor implements BackupContributor {
  static const fileName = 'physiqueos/profile.json';

  final UserDataSource _users;
  final ConfigRepository _config;

  const ProfileBackupContributor(this._users, this._config);

  @override
  Future<List<ArchiveFile>> exportFiles() async {
    if (!await _users.hasUserData()) return const [];
    final user = await _users.getUserData();
    final config = await _config.getConfig();
    final bytes = utf8.encode(
      jsonEncode({
        'birthday': user.birthday.toIso8601String(),
        'heightCm': user.heightCM,
        'weightKg': user.weightKG,
        'gender': user.gender.name,
        'goal': user.goal.name,
        'activity': user.pal.name,
        'weeklyGoalKg': ?user.weeklyWeightGoalKg,
        'caloriesProfile': ?user.caloriesProfile?.name,
        'targetWeightKg': ?user.targetWeightKg,
        'taper': user.caloriesTaperEnabled,
        'weightUnit': config.bodyWeightUnit.name,
        'imperialHeight': config.usesImperialHeightUnits,
        'imperialFood': config.usesImperialFoodUnits,
      }),
    );
    return [ArchiveFile(fileName, bytes.length, bytes)];
  }

  @override
  Future<Future<void> Function()?> prepareImport(Archive archive) async {
    final file = archive.findFile(fileName);
    if (file == null) return null;
    final (user, setUnits) = decodeJsonObject(
      file,
      (json) => (_read(json), _readUnits(json)),
    );
    return () async {
      if (await _users.hasUserData()) return;
      await setUnits();
      await _users.saveUserData(user);
    };
  }

  Future<void> Function() _readUnits(Map<String, dynamic> json) {
    final weight = BodyWeightUnit.values.byName(json['weightUnit'] as String);
    return () async {
      await _config.setConfigBodyWeightUnit(weight);
      await _config.setConfigUsesImperialHeightUnits(
        json['imperialHeight'] == true,
      );
      await _config.setConfigUsesImperialFoodUnits(
        json['imperialFood'] == true,
      );
    };
  }

  static UserDBO _read(Map<String, dynamic> json) {
    double positive(String key) {
      final value = (json[key] as num).toDouble();
      if (value <= 0) throw FormatException('Not above zero', key);
      return value;
    }

    return UserDBO(
      birthday: DateTime.parse(json['birthday'] as String),
      heightCM: positive('heightCm'),
      weightKG: positive('weightKg'),
      gender: UserGenderDBO.values.byName(json['gender'] as String),
      goal: UserWeightGoalDBO.values.byName(json['goal'] as String),
      pal: UserPALDBO.values.byName(json['activity'] as String),
      weeklyWeightGoalKg: (json['weeklyGoalKg'] as num?)?.toDouble(),
      caloriesProfile: switch (json['caloriesProfile']) {
        final String name => CaloriesProfileDBO.values.byName(name),
        _ => null,
      },
      targetWeightKg: json['targetWeightKg'] == null
          ? null
          : positive('targetWeightKg'),
      caloriesTaperEnabled: json['taper'] == true,
    );
  }
}
