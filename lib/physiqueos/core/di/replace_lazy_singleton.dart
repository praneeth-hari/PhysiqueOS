// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:get_it/get_it.dart';

/// Replaces an upstream `registerLazySingleton<T>` with a PhysiqueOS
/// implementation registered under the same type [T].
///
/// Both preconditions are checked with explicit `if`/`throw` statements,
/// never `assert`, so they also run in release builds. A failure throws a
/// [StateError] out of `initLocator`, which stops startup visibly instead of
/// leaving the upstream registration silently in place.
///
/// - [T] must already be registered. If upstream renamed or re-typed the
///   registration, the replacement must not silently become a second,
///   unused registration.
/// - [T] must not have been resolved yet. A dependent that already holds the
///   upstream instance would keep using it after the swap.
///
/// `allowReassignment` is never touched: the old registration is removed with
/// `unregister` and the new one added normally.
Future<void> replaceLazySingleton<T extends Object>(
  GetIt locator,
  T Function() factory,
) async {
  if (!locator.isRegistered<T>()) {
    throw StateError('PhysiqueOS: $T is not registered upstream');
  }
  final bool alreadyResolved;
  try {
    alreadyResolved = locator.checkLazySingletonInstanceExists<T>();
  } on StateError {
    // GetIt throws when the registration is not a lazy singleton, e.g. a
    // factory: replacing it with a singleton would change its lifetime.
    throw StateError('PhysiqueOS: $T is not a lazy singleton upstream');
  }
  if (alreadyResolved) {
    throw StateError('PhysiqueOS: $T was resolved before S1');
  }
  await locator.unregister<T>();
  locator.registerLazySingleton<T>(factory);
}
