// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:opennutritracker/physiqueos/core/di/replace_lazy_singleton.dart';

class _Service {
  String get name => 'upstream';
}

class _PhysiqueService extends _Service {
  @override
  String get name => 'physiqueos';
}

class _Dependent {
  final _Service service;
  _Dependent(this.service);
}

void main() {
  late GetIt locator;

  setUp(() {
    locator = GetIt.asNewInstance();
  });

  test('replaces an unresolved lazy singleton under the same type', () async {
    locator.registerLazySingleton<_Service>(_Service.new);

    await replaceLazySingleton<_Service>(locator, _PhysiqueService.new);

    expect(locator<_Service>(), isA<_PhysiqueService>());
    expect(locator.allowReassignment, isFalse);
  });

  test('dependents registered earlier resolve the replacement', () async {
    locator.registerLazySingleton<_Service>(_Service.new);
    locator.registerLazySingleton<_Dependent>(() => _Dependent(locator()));
    locator.registerFactory<_Dependent>(
      () => _Dependent(locator()),
      instanceName: 'factory',
    );

    await replaceLazySingleton<_Service>(locator, _PhysiqueService.new);

    expect(locator<_Dependent>().service.name, 'physiqueos');
    expect(
      locator<_Dependent>(instanceName: 'factory').service.name,
      'physiqueos',
    );
  });

  test('throws StateError when the type is not registered', () async {
    await expectLater(
      replaceLazySingleton<_Service>(locator, _PhysiqueService.new),
      throwsA(
        isA<StateError>().having(
          (e) => e.message,
          'message',
          'PhysiqueOS: _Service is not registered upstream',
        ),
      ),
    );
    expect(locator.isRegistered<_Service>(), isFalse);
  });

  test('throws StateError and keeps upstream when already resolved', () async {
    locator.registerLazySingleton<_Service>(_Service.new);
    final held = locator<_Service>();

    await expectLater(
      replaceLazySingleton<_Service>(locator, _PhysiqueService.new),
      throwsA(
        isA<StateError>().having(
          (e) => e.message,
          'message',
          'PhysiqueOS: _Service was resolved before S1',
        ),
      ),
    );
    expect(identical(locator<_Service>(), held), isTrue);
  });

  test('throws StateError for a factory registration', () async {
    locator.registerFactory<_Service>(_Service.new);

    await expectLater(
      replaceLazySingleton<_Service>(locator, _PhysiqueService.new),
      throwsA(
        isA<StateError>().having(
          (e) => e.message,
          'message',
          'PhysiqueOS: _Service is not a lazy singleton upstream',
        ),
      ),
    );
    expect(locator<_Service>(), isNot(isA<_PhysiqueService>()));
  });
}
