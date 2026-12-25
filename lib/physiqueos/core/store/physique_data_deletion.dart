// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:opennutritracker/core/domain/entity/profile_entity.dart';
import 'package:opennutritracker/core/domain/usecase/delete_all_user_data_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/delete_profile_usecase.dart';
import 'package:opennutritracker/physiqueos/core/store/physique_store.dart';
import 'package:opennutritracker/physiqueos/core/utils/profile_picture_files.dart';

/// Upstream's "delete all data", then the active profile's PhysiqueOS data.
///
/// Registered by `registerPhysiqueOS` in place of [DeleteAllUserDataUsecase]
/// (plan AD-3). Upstream deliberately clears only the active profile and keeps
/// the libraries shared by every profile; PhysiqueOS follows the same rule.
class PhysiqueDeleteAllUserDataUsecase extends DeleteAllUserDataUsecase {
  final PhysiqueStore _store;

  PhysiqueDeleteAllUserDataUsecase(
    super.hiveDBProvider,
    super.reminders,
    super.aiCredentials,
    this._store, {
    super.calorieWidgetStore,
    super.forgetTipRecord,
  });

  @override
  Future<void> deleteAll() async {
    await super.deleteAll();
    await _store.clearActiveProfile();
  }
}

/// Upstream's "delete profile", then that profile's PhysiqueOS box and the
/// whole photo its picture was cut from.
///
/// Registered by `registerPhysiqueOS` in place of [DeleteProfileUsecase]
/// (plan AD-3).
class PhysiqueDeleteProfileUsecase extends DeleteProfileUsecase {
  final PhysiqueStore _store;

  PhysiqueDeleteProfileUsecase(
    super.profileRepository,
    super.hiveDBProvider,
    super.switchProfileUsecase,
    this._store,
  );

  @override
  Future<void> deleteProfile(ProfileEntity profile) async {
    await super.deleteProfile(profile);
    await _store.deleteProfileData(profile.boxSuffix);
    await ProfilePictureFiles.deleteOthers(profile.id);
  }
}
