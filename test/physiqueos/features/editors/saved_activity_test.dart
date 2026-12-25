// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/domain/entity/custom_activity_template_entity.dart';
import 'package:opennutritracker/core/domain/entity/physical_activity_entity.dart';
import 'package:opennutritracker/core/domain/usecase/delete_custom_activity_template_usecase.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/features/activity_detail/presentation/bloc/activity_detail_bloc.dart';
import 'package:opennutritracker/features/activity_detail/presentation/widget/activity_detail_bottom_sheet.dart';

import '../../../helpers/test_l10n.dart';
import '../../physique_app.dart';

class _Templates extends Fake
    implements ActivityDetailBloc, DeleteCustomActivityTemplateUsecase {
  final names = ['Garden', 'Stairs'];

  @override
  Future<List<CustomActivityTemplateEntity>>
  loadCustomActivityTemplates() async => [
    for (final name in names)
      CustomActivityTemplateEntity(name: name, typicalKcal: 120),
  ];

  @override
  Future<void> deleteTemplate(String name) async => names.remove(name);
}

void main() {
  testWidgets('a saved activity is deleted after a question', (tester) async {
    final templates = _Templates();
    locator.registerSingleton<DeleteCustomActivityTemplateUsecase>(templates);
    addTearDown(locator.reset);
    tester.view
      ..physicalSize = const Size(420, 1400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final kcal = TextEditingController();
    addTearDown(kcal.dispose);
    await tester.pumpWidget(
      physiqueApp(
        Scaffold(
          body: ActivityDetailBottomSheet(
            activityEntity: PhysicalActivityEntity.custom,
            quantityTextController: kcal,
            activityDetailBloc: templates,
            onAddButtonPressed:
                (_, {templateName, saveAsTemplate = false}) async {},
          ),
        ),
      ),
    );
    await tester.tapId('activity-detail-pick-template');

    await tester.tapId('activity-template-delete-1');
    expect(find.textContaining('Garden'), findsNWidgets(2));
    await tester.tap(find.text(l10nEn.dialogCancelLabel));
    await settleStorage(tester);
    expect(templates.names, hasLength(2));

    await tester.tapId('activity-template-delete-1');
    await tester.tap(find.text(l10nEn.dialogDeleteLabel).last);
    await settleStorage(tester);
    expect(templates.names, ['Stairs']);
    expect(find.text('Garden'), findsNothing);

    // The others still fill in the form.
    await tester.tap(find.text('Stairs'));
    await settleStorage(tester);
    expect(kcal.text, '120');
  });
}
