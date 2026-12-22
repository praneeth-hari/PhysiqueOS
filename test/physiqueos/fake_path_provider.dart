// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

/// A folder for this test, which also stands in for the app's own folders.
/// Upstream's import writes pictures there.
Future<Directory> useTemporaryAppFolder() async {
  final dir = await Directory.systemTemp.createTemp('physiqueos_test');
  final original = PathProviderPlatform.instance;
  PathProviderPlatform.instance = _FakePathProvider(dir.path);
  addTearDown(() async {
    PathProviderPlatform.instance = original;
    await dir.delete(recursive: true);
  });
  return dir;
}

class _FakePathProvider extends PathProviderPlatform
    with MockPlatformInterfaceMixin {
  final String _path;

  _FakePathProvider(this._path);

  @override
  Future<String?> getApplicationDocumentsPath() async => _path;

  @override
  Future<String?> getApplicationSupportPath() async => _path;

  @override
  Future<String?> getTemporaryPath() async => _path;
}
