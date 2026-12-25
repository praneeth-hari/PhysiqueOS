// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:get_it/get_it.dart';
import 'package:opennutritracker/core/domain/usecase/add_water_intake_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_user_usecase.dart';
import 'package:opennutritracker/core/utils/widget/calorie_widget_writer.dart';
import 'package:opennutritracker/physiqueos/core/di/replace_lazy_singleton.dart';
import 'package:opennutritracker/physiqueos/core/refresh_logged_days.dart';
import 'package:opennutritracker/physiqueos/features/home_widgets/data/physique_calorie_widget_store.dart';
import 'package:opennutritracker/physiqueos/features/home_widgets/data/widget_reader.dart';
import 'package:opennutritracker/physiqueos/features/home_widgets/data/widget_store.dart';
import 'package:opennutritracker/physiqueos/features/home_widgets/domain/home_widgets.dart';

Future<void> registerHomeWidgets(
  GetIt locator, {
  WidgetStore store = const HomeWidgetStore(),
}) async {
  locator.registerLazySingleton<HomeWidgets>(
    () => HomeWidgets(
      store,
      read: WidgetReader(locator).read,
      hasUserData: () => locator<GetUserUsecase>().hasUserData(),
      addWater: (drink) => locator<AddWaterIntakeUsecase>().addEntry(drink),
      onWater: refreshLoggedDays,
    ),
  );
  await replaceLazySingleton<CalorieWidgetStore>(
    locator,
    () => PhysiqueCalorieWidgetStore(
      HomeWidgetCalorieStore(),
      locator<HomeWidgets>(),
    ),
  );
}
