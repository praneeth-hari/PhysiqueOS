// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:opennutritracker/core/data/data_source/config_data_source.dart';
import 'package:opennutritracker/core/data/data_source/custom_activity_template_data_source.dart';
import 'package:opennutritracker/core/data/data_source/custom_activity_template_dbo.dart';
import 'package:opennutritracker/core/data/data_source/custom_meal_data_source.dart';
import 'package:opennutritracker/core/data/data_source/favourite_meal_data_source.dart';
import 'package:opennutritracker/core/data/data_source/intake_data_source.dart';
import 'package:opennutritracker/core/data/data_source/recipe_data_source.dart';
import 'package:opennutritracker/core/data/data_source/tracked_day_data_source.dart';
import 'package:opennutritracker/core/data/data_source/user_activity_data_source.dart';
import 'package:opennutritracker/core/data/data_source/user_activity_dbo.dart';
import 'package:opennutritracker/core/data/data_source/water_intake_data_source.dart';
import 'package:opennutritracker/core/data/data_source/weight_log_data_source.dart';
import 'package:opennutritracker/core/data/dbo/config_dbo.dart';
import 'package:opennutritracker/core/data/dbo/fasting_session_dbo.dart';
import 'package:opennutritracker/core/data/dbo/favourite_meal_dbo.dart';
import 'package:opennutritracker/core/data/dbo/intake_dbo.dart';
import 'package:opennutritracker/core/data/dbo/meal_dbo.dart';
import 'package:opennutritracker/core/data/dbo/recipe_dbo.dart';
import 'package:opennutritracker/core/data/dbo/tracked_day_dbo.dart';
import 'package:opennutritracker/core/data/dbo/water_intake_dbo.dart';
import 'package:opennutritracker/core/data/dbo/weight_log_dbo.dart';
import 'package:opennutritracker/core/data/repository/config_repository.dart';
import 'package:opennutritracker/core/data/repository/custom_activity_template_repository.dart';
import 'package:opennutritracker/core/data/repository/favourite_meal_repository.dart';
import 'package:opennutritracker/core/data/repository/intake_repository.dart';
import 'package:opennutritracker/core/data/repository/recipe_repository.dart';
import 'package:opennutritracker/core/data/repository/tracked_day_repository.dart';
import 'package:opennutritracker/core/data/repository/user_activity_repository.dart';
import 'package:opennutritracker/core/data/repository/weight_log_repository.dart';
import 'package:opennutritracker/features/fasting/data/data_source/fasting_data_source.dart';
import 'package:opennutritracker/features/settings/domain/export_import_failure.dart';
import 'package:opennutritracker/features/settings/domain/usecase/export_data_usecase.dart';
import 'package:opennutritracker/features/settings/domain/usecase/import_data_usecase.dart';
import 'package:opennutritracker/features/settings/presentation/bloc/export_import_bloc.dart';
import 'package:opennutritracker/physiqueos/core/backup/backup_contributor.dart';
import 'package:opennutritracker/physiqueos/core/backup/water_fasting_backup.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import '../../../helpers/fake_hive_db_provider.dart';
import '../../../helpers/hive_test_setup.dart';

class _FakePathProvider extends PathProviderPlatform
    with MockPlatformInterfaceMixin {
  _FakePathProvider(this.root);

  final String root;

  @override
  Future<String?> getApplicationDocumentsPath() async => root;
}

/// Same shape as upstream's `import_data_usecase_upsert_test.dart`.
final class _PickedFile extends PlatformFile {
  _PickedFile(this.name, this.uri);

  @override
  final String name;

  @override
  final Uri uri;

  @override
  Never get xFile => throw UnimplementedError();

  @override
  int? lengthSync() => null;

  @override
  Future<int> length() => File(path!).length();

  @override
  Future<Uint8List> readAsBytes() => File(path!).readAsBytes();

  @override
  Stream<Uint8List> readAsByteStream() => File(path!).openRead().cast();
}

/// Every box upstream's export and import touch, for one device.
class _Device {
  _Device(this.provider, this._boxes);

  final FakeHiveDBProvider provider;
  final List<Box<dynamic>> _boxes;

  static Future<_Device> open(String tag) async {
    Future<Box<T>> box<T>(String name) => Hive.openBox<T>('${name}_$tag');
    final config = await box<ConfigDBO>('config');
    final intake = await box<IntakeDBO>('intake');
    final activity = await box<UserActivityDBO>('activity');
    final tracked = await box<TrackedDayDBO>('tracked');
    final customMeal = await box<MealDBO>('custom_meal');
    final recipe = await box<RecipeDBO>('recipe');
    final template = await box<CustomActivityTemplateDBO>('template');
    final weight = await box<WeightLogDBO>('weight');
    final water = await box<WaterIntakeDBO>('water');
    final fasting = await box<FastingSessionDBO>('fasting');
    final favourite = await box<FavouriteMealDBO>('favourite');
    return _Device(
      FakeHiveDBProvider(
        configBox: config,
        intakeBox: intake,
        userActivityBox: activity,
        trackedDayBox: tracked,
        customMealBox: customMeal,
        recipeBox: recipe,
        customActivityTemplateBox: template,
        weightLogBox: weight,
        waterIntakeBox: water,
        fastingBox: fasting,
        favouriteMealBox: favourite,
      ),
      [
        config,
        intake,
        activity,
        tracked,
        customMeal,
        recipe,
        template,
        weight,
        water,
        fasting,
        favourite,
      ],
    );
  }

  WaterIntakeDataSource get water => WaterIntakeDataSource(provider);
  FastingDataSource get fasting => FastingDataSource(provider);

  List<BackupContributor> get contributors => [
    WaterIntakeBackupContributor(water),
    FastingBackupContributor(fasting),
  ];

  FavouriteMealRepository get _favourites => FavouriteMealRepository(
    FavouriteMealDataSource(provider),
    CustomMealDataSource(provider),
    RecipeDataSource(provider),
  );

  ExportDataUsecase exporter() => ExportDataUsecase(
    UserActivityRepository(UserActivityDataSource(provider)),
    IntakeRepository(IntakeDataSource(provider)),
    TrackedDayRepository(TrackedDayDataSource(provider)),
    RecipeRepository(RecipeDataSource(provider)),
    CustomMealDataSource(provider),
    WeightLogRepository(WeightLogDataSource(provider)),
    CustomActivityTemplateRepository(
      CustomActivityTemplateDataSource(provider),
    ),
    ConfigRepository(ConfigDataSource(provider)),
    _favourites,
    backupContributors: contributors,
  );

  ImportDataUsecase importer(File zip) => ImportDataUsecase(
    UserActivityRepository(UserActivityDataSource(provider)),
    IntakeRepository(IntakeDataSource(provider)),
    TrackedDayRepository(TrackedDayDataSource(provider)),
    RecipeRepository(RecipeDataSource(provider)),
    WeightLogRepository(WeightLogDataSource(provider)),
    CustomActivityTemplateRepository(
      CustomActivityTemplateDataSource(provider),
    ),
    ConfigRepository(ConfigDataSource(provider)),
    _favourites,
    pickFile: () async => _PickedFile('backup.zip', zip.uri),
    backupContributors: contributors,
  );

  Future<void> close() async {
    for (final box in _boxes) {
      await box.deleteFromDisk();
    }
  }
}

WaterIntakeDBO _water(String id, int ml) =>
    WaterIntakeDBO(id: id, dateTime: DateTime(2026, 10, 1, 9), amountMl: ml);

FastingSessionDBO _fast(String id, {int minutes = 960}) => FastingSessionDBO(
  id: id,
  startedAt: DateTime(2026, 10, 1, 20),
  targetDurationMinutes: minutes,
  completedAt: DateTime(2026, 10, 2, 12),
);

Archive _archive(Map<String, String> files) {
  final archive = Archive();
  files.forEach((name, content) {
    final bytes = utf8.encode(content);
    archive.addFile(ArchiveFile(name, bytes.length, bytes));
  });
  return archive;
}

Future<bool> _import(ImportDataUsecase usecase) => usecase.importData(
  ExportImportBloc.userActivityJsonFileName,
  ExportImportBloc.userIntakeJsonFileName,
  ExportImportBloc.trackedDayJsonFileName,
  ExportImportBloc.recipeJsonFileName,
  ExportImportBloc.weightLogJsonFileName,
  ExportImportBloc.customActivityTemplateJsonFileName,
);

Future<Archive> _export(ExportDataUsecase usecase) => usecase.assembleArchive(
  format: ExportFormat.json,
  userActivityJsonFileName: ExportImportBloc.userActivityJsonFileName,
  userIntakeJsonFileName: ExportImportBloc.userIntakeJsonFileName,
  trackedDayJsonFileName: ExportImportBloc.trackedDayJsonFileName,
  recipeJsonFileName: ExportImportBloc.recipeJsonFileName,
  weightLogJsonFileName: ExportImportBloc.weightLogJsonFileName,
  customActivityTemplateJsonFileName:
      ExportImportBloc.customActivityTemplateJsonFileName,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late PathProviderPlatform originalPathProvider;
  late _Device source;
  late _Device target;

  setUpAll(() => registerHiveAdaptersOnce());

  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync('physiqueos_backup_test');
    Hive.init(tempDir.path);
    originalPathProvider = PathProviderPlatform.instance;
    PathProviderPlatform.instance = _FakePathProvider(tempDir.path);
    source = await _Device.open('source');
    target = await _Device.open('target');
  });

  tearDown(() async {
    PathProviderPlatform.instance = originalPathProvider;
    await source.close();
    await target.close();
    await Hive.close();
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  File writeZip(Archive archive) =>
      File('${tempDir.path}/backup.zip')
        ..writeAsBytesSync(ZipEncoder().encode(archive));

  group('contributors', () {
    test('a missing file is not an error: older zips still import', () async {
      for (final contributor in target.contributors) {
        expect(await contributor.prepareImport(Archive()), isNull);
      }
    });

    test('a file that does not parse fails before anything is written', () {
      for (final content in ['not json', '{"id":"a"}', '[{"id":1}]']) {
        final archive = _archive({
          WaterIntakeBackupContributor.fileName: content,
          FastingBackupContributor.fileName: content,
        });
        for (final contributor in target.contributors) {
          expect(
            contributor.prepareImport(archive),
            throwsA(
              isA<ExportImportFailure>().having(
                (f) => f.reason,
                'reason',
                ExportImportFailureReason.unreadableOrWrongFormat,
              ),
            ),
            reason: '$content via ${contributor.runtimeType}',
          );
        }
      }
    });

    test('a non-finite number is refused, as upstream refuses it', () {
      final archive = _archive({
        WaterIntakeBackupContributor.fileName:
            '[{"id":"a","dateTime":"2026-10-01T09:00:00.000",'
            '"amountMl":1e999}]',
      });
      expect(
        WaterIntakeBackupContributor(target.water).prepareImport(archive),
        throwsA(isA<ExportImportFailure>()),
      );
    });
  });

  group('through upstream export and import (seam S6)', () {
    test('water and fasting survive an export and import', () async {
      await source.water.addAllEntries([_water('w1', 250), _water('w2', 500)]);
      await source.fasting.addSession(_fast('f1'));

      final archive = await _export(source.exporter());
      expect(
        archive.findFile(WaterIntakeBackupContributor.fileName),
        isNotNull,
      );
      expect(archive.findFile(FastingBackupContributor.fileName), isNotNull);

      expect(await _import(target.importer(writeZip(archive))), isTrue);

      final water = await target.water.allEntries()
        ..sort((a, b) => a.id.compareTo(b.id));
      expect(water.map((w) => (w.id, w.amountMl)), [('w1', 250), ('w2', 500)]);
      final fasts = await target.fasting.allSessions();
      expect(fasts.single.toJson(), _fast('f1').toJson());
    });

    test('importing the same zip twice leaves one copy of each row and '
        'keeps rows that are only on the device', () async {
      await source.water.addEntry(_water('w1', 250));
      await source.fasting.addSession(_fast('f1'));
      await target.water.addEntry(_water('w1', 100));
      await target.water.addEntry(_water('only-here', 300));
      await target.fasting.addSession(_fast('f1', minutes: 720));
      final zip = writeZip(await _export(source.exporter()));

      expect(await _import(target.importer(zip)), isTrue);
      expect(await _import(target.importer(zip)), isTrue);

      final water = await target.water.allEntries()
        ..sort((a, b) => a.id.compareTo(b.id));
      expect(
        water.map((w) => (w.id, w.amountMl)),
        [('only-here', 300), ('w1', 250)],
        reason: 'the export is the source of truth for ids it holds',
      );
      final fasts = await target.fasting.allSessions();
      expect(fasts.single.targetDurationMinutes, 960);
    });

    test('a bad water file aborts the whole import before any write', () async {
      await source.fasting.addSession(_fast('f1'));
      final archive = await _export(source.exporter());
      final bad = Archive();
      for (final file in archive.files) {
        if (file.name != WaterIntakeBackupContributor.fileName) {
          bad.addFile(file);
        }
      }
      final bytes = utf8.encode('[{"id":');
      bad.addFile(
        ArchiveFile(WaterIntakeBackupContributor.fileName, bytes.length, bytes),
      );

      await expectLater(
        _import(target.importer(writeZip(bad))),
        throwsA(isA<ExportImportFailure>()),
      );

      expect(await target.fasting.allSessions(), isEmpty);
      expect(await target.water.allEntries(), isEmpty);
    });

    test('an upstream zip without PhysiqueOS files still imports', () async {
      final archive = await _export(source.exporter());
      final upstreamOnly = Archive();
      for (final file in archive.files) {
        if (file.name != WaterIntakeBackupContributor.fileName &&
            file.name != FastingBackupContributor.fileName) {
          upstreamOnly.addFile(file);
        }
      }
      await target.water.addEntry(_water('kept', 200));

      expect(await _import(target.importer(writeZip(upstreamOnly))), isTrue);
      expect((await target.water.allEntries()).single.id, 'kept');
    });

    test('without contributors the export has no PhysiqueOS files', () async {
      await source.water.addEntry(_water('w1', 250));
      final provider = source.provider;
      final archive = await _export(
        ExportDataUsecase(
          UserActivityRepository(UserActivityDataSource(provider)),
          IntakeRepository(IntakeDataSource(provider)),
          TrackedDayRepository(TrackedDayDataSource(provider)),
          RecipeRepository(RecipeDataSource(provider)),
          CustomMealDataSource(provider),
          WeightLogRepository(WeightLogDataSource(provider)),
          CustomActivityTemplateRepository(
            CustomActivityTemplateDataSource(provider),
          ),
          ConfigRepository(ConfigDataSource(provider)),
          source._favourites,
        ),
      );
      expect(archive.findFile(WaterIntakeBackupContributor.fileName), isNull);
      expect(archive.findFile(FastingBackupContributor.fileName), isNull);
    });
  });
}
