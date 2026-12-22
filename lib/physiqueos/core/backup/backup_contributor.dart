// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:opennutritracker/features/settings/domain/export_import_failure.dart';

/// Adds files to upstream's JSON backup and restores them (seam S6).
///
/// Upstream's archive writer is private, so `ExportDataUsecase` and
/// `ImportDataUsecase` call every registered contributor at one marked spot
/// each. A contributor follows upstream's import contract:
/// - [prepareImport] reads and validates its files **before anything is
///   written**, throwing an [ExportImportFailure] for a file that does not
///   parse, so a bad zip changes nothing;
/// - the write it returns runs later, inside upstream's import lock, and must
///   be idempotent: importing the same zip twice changes nothing.
/// A missing file is not an error: zips from older versions still import.
abstract class BackupContributor {
  /// Files to add to a JSON export. Runs inside upstream's export lock.
  Future<List<ArchiveFile>> exportFiles();

  /// Validates this contributor's files in [archive] and returns the write
  /// that restores them, or null when the archive has none of them.
  Future<Future<void> Function()?> prepareImport(Archive archive);
}

/// The contributors registered by `registerPhysiqueOS`, in export order.
class BackupContributors {
  final List<BackupContributor> all;

  const BackupContributors(this.all);
}

/// A JSON array file, as upstream writes its per-type files.
ArchiveFile jsonListFile(String name, List<Map<String, dynamic>> rows) {
  final bytes = utf8.encode(jsonEncode(rows));
  return ArchiveFile(name, bytes.length, bytes);
}

/// Decodes [entry] as a JSON array of objects with [fromJson], failing the
/// way upstream's import does: an [ExportImportFailure] with reason
/// `unreadableOrWrongFormat`, also for a non-finite number.
List<T> decodeJsonList<T>(
  ArchiveFile entry,
  T Function(Map<String, dynamic>) fromJson,
) => _decode(
  entry,
  (decoded) =>
      (decoded as List).cast<Map<String, dynamic>>().map(fromJson).toList(),
);

/// Decodes [entry] as one JSON object with [fromJson], failing like
/// [decodeJsonList].
T decodeJsonObject<T>(
  ArchiveFile entry,
  T Function(Map<String, dynamic>) fromJson,
) => _decode(entry, (decoded) => fromJson(decoded as Map<String, dynamic>));

T _decode<T>(ArchiveFile entry, T Function(Object? decoded) read) {
  return ExportImportFailure.guardSync(
    ExportImportFailureReason.unreadableOrWrongFormat,
    'Could not parse ${entry.name}',
    () {
      final decoded = jsonDecode(
        utf8.decode(entry.content as List<int>),
        reviver: (key, value) {
          if (value is double && !value.isFinite) {
            throw FormatException('Not a finite number', '$key');
          }
          return value;
        },
      );
      return read(decoded);
    },
  );
}
