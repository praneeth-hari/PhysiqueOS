// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/data/data_source/weight_log_data_source.dart';
import 'package:opennutritracker/core/data/repository/config_repository.dart';
import 'package:opennutritracker/core/data/repository/user_repository.dart';
import 'package:opennutritracker/core/data/repository/weight_log_repository.dart';
import 'package:opennutritracker/core/data/data_source/user_data_source.dart';
import 'package:opennutritracker/core/domain/entity/user_entity.dart';
import 'package:opennutritracker/core/domain/usecase/add_weight_log_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/delete_weight_log_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_weight_log_usecase.dart';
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

  testWidgets("today's weight reaches the profile, Home and the day's goal "
      '(seam S12)', (tester) async {
    final h = (await tester.runAsync(
      () => GoalHarness.create(physiqueOS: true),
    ))!;
    addTearDown(h.dispose);
    final profile = _Profile();
    locator.registerSingleton<ProfileBloc>(profile);
    final log = WeightLogRepository(WeightLogDataSource(h.db));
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
    await tester.tapId('weight-history-add');
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.bySemanticsIdentifier('weight-history-weight-input'),
        matching: find.byType(TextField),
      ),
      '77',
    );
    await tester.tap(find.text(l10nEn.dialogOKLabel));
    await settleStorage(tester);

    expect(profile.updated.single.weightKG, 77);
  });
}
