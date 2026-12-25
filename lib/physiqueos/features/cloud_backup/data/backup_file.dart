// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:file_picker/file_picker.dart';
import 'package:opennutritracker/core/utils/user_image_storage.dart';
import 'package:opennutritracker/features/settings/domain/export_import_failure.dart';
import 'package:opennutritracker/features/settings/domain/usecase/export_data_usecase.dart';
import 'package:opennutritracker/features/settings/domain/usecase/import_data_usecase.dart';
import 'package:opennutritracker/features/settings/presentation/bloc/export_import_bloc.dart';
import 'package:opennutritracker/physiqueos/features/cloud_backup/domain/cloud_failure.dart';
import 'package:opennutritracker/physiqueos/features/photos/data/meal_photo_repository.dart';
import 'package:opennutritracker/physiqueos/features/photos/data/photo_repository.dart';

/// Upstream's JSON backup, made for and read from Google Drive.
class BackupFile {
  final ExportDataUsecase Function({required bool withMealPictures}) _export;
  final ImportDataUsecase Function(PickImportFile pickFile) _import;

  const BackupFile(this._export, this._import);

  /// The same data gives the same archive, so [printOf] can tell whether
  /// anything changed.
  Future<Archive> collect({required bool withMealPictures}) async {
    // Upstream's `exportData` ends in the file picker, so this is the only way
    // to the archive itself.
    final all = await _export(withMealPictures: withMealPictures)
        // ignore: invalid_use_of_visible_for_testing_member
        .assembleArchive(
          format: ExportFormat.json,
          userActivityJsonFileName: ExportImportBloc.userActivityJsonFileName,
          userIntakeJsonFileName: ExportImportBloc.userIntakeJsonFileName,
          trackedDayJsonFileName: ExportImportBloc.trackedDayJsonFileName,
          recipeJsonFileName: ExportImportBloc.recipeJsonFileName,
          weightLogJsonFileName: ExportImportBloc.weightLogJsonFileName,
          customActivityTemplateJsonFileName:
              ExportImportBloc.customActivityTemplateJsonFileName,
          goalSettingsJsonFileName: ExportImportBloc.goalSettingsJsonFileName,
          favouriteJsonFileName: ExportImportBloc.favouriteJsonFileName,
        );
    final archive = Archive();
    for (final file in all.files) {
      if (mayLeavePhone(file.name, withMealPictures: withMealPictures)) {
        archive.addFile(file);
      }
    }
    return archive;
  }

  /// A list of what goes, not of what stays, so nothing new gets out unnoticed.
  /// Progress photos never go, also when the user has them in the backup they
  /// save themselves.
  static bool mayLeavePhone(String name, {required bool withMealPictures}) {
    if (name.startsWith(PhotoBackupContributor.prefix)) return false;
    final isMealPicture =
        name.startsWith(MealPhotoBackupContributor.prefix) ||
        UserImageStorage.sanitizeRelative(name) != null;
    return isMealPicture ? withMealPictures : name.endsWith('.json');
  }

  static String printOf(Archive archive) => getCrc32(
    utf8.encode(
      [
        for (final file in archive.files)
          '${file.name}:${getCrc32(file.content as List<int>)}',
      ].join('\n'),
    ),
  ).toRadixString(16);

  /// Away from the screen's thread: pictures take a while.
  static Future<Uint8List> zip(Archive archive) {
    final files = [
      for (final file in archive.files)
        (file.name, Uint8List.fromList(file.content as List<int>)),
    ];
    return Isolate.run(() {
      final copy = Archive();
      for (final (name, bytes) in files) {
        copy.addFile(ArchiveFile(name, bytes.length, bytes));
      }
      return Uint8List.fromList(ZipEncoder().encode(copy));
    });
  }

  /// Adds the backup to what is on the phone, as upstream's import does.
  Future<void> restore(Uint8List zip) async {
    final folder = await Directory.systemTemp.createTemp('physiqueos_restore');
    try {
      final file = File('${folder.path}/backup.zip');
      await file.writeAsBytes(zip, flush: true);
      final isDone = await _import(() async => _DownloadedFile(file))
          .importData(
            ExportImportBloc.userActivityJsonFileName,
            ExportImportBloc.userIntakeJsonFileName,
            ExportImportBloc.trackedDayJsonFileName,
            ExportImportBloc.recipeJsonFileName,
            ExportImportBloc.weightLogJsonFileName,
            ExportImportBloc.customActivityTemplateJsonFileName,
            goalSettingsJsonFileName: ExportImportBloc.goalSettingsJsonFileName,
            favouriteJsonFileName: ExportImportBloc.favouriteJsonFileName,
          );
      if (!isDone) {
        throw const CloudFailure(CloudProblem.failed, 'The profile changed');
      }
    } on ExportImportFailure {
      throw const CloudFailure(CloudProblem.unreadable);
    } finally {
      await folder.delete(recursive: true);
    }
  }
}

/// A file of ours, as upstream's import takes one from the file picker.
final class _DownloadedFile extends PlatformFile {
  final File _file;

  _DownloadedFile(this._file);

  @override
  String get name => 'backup.zip';

  @override
  Uri get uri => _file.uri;

  @override
  Never get xFile => throw UnsupportedError('Only read by path');

  @override
  int? lengthSync() => _file.lengthSync();

  @override
  Future<int?> length() => _file.length();

  @override
  Future<Uint8List> readAsBytes() => _file.readAsBytes();

  @override
  Stream<Uint8List> readAsByteStream() =>
      _file.openRead().map(Uint8List.fromList);
}
