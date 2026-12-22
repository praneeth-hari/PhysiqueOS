// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:logging/logging.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/core/utils/user_image_storage.dart';
import 'package:opennutritracker/physiqueos/core/backup/backup_contributor.dart';
import 'package:opennutritracker/physiqueos/core/store/physique_store.dart';

/// The active profile's records of one kind, each a JSON object in
/// [PhysiqueStore]'s profile box under `<prefix>:<id>`.
///
/// [toJson]'s fields are append-only: an older build ignores fields it does
/// not know, so a change it would misread needs a new prefix.
class JsonRecords<T> {
  static final _log = Logger('JsonRecords');

  final PhysiqueStore store;
  final String prefix;
  final T Function(String id, Map<String, dynamic> json) fromJson;
  final Map<String, dynamic> Function(T record) toJson;

  const JsonRecords(
    this.store, {
    required this.prefix,
    required this.fromJson,
    required this.toJson,
  });

  String _key(String id) => '$prefix:$id';

  /// Null when there is none, it cannot be read, or a profile switch overtook
  /// the call.
  Future<T?> get(String id, {ProfileStamp? startedOn}) => store.run<T?>(
    (boxes) async => _read(id, boxes.profile.get(_key(id))),
    startedOn: startedOn,
  );

  /// Every record that can be read, by id.
  Future<Map<String, T>> getAll({ProfileStamp? startedOn}) async {
    final stored = await _raw(startedOn: startedOn);
    return {
      for (final MapEntry(key: id, :value) in stored.entries)
        id: ?_read(id, value),
    };
  }

  /// Returns false, having written nothing, when a profile switch overtook
  /// the call.
  Future<bool> put(String id, T record, {ProfileStamp? startedOn}) async =>
      await store.run((boxes) async {
        await boxes.profile.put(_key(id), jsonEncode(toJson(record)));
        return true;
      }, startedOn: startedOn) ??
      false;

  Future<bool> delete(String id, {ProfileStamp? startedOn}) async =>
      await store.run((boxes) async {
        await boxes.profile.delete(_key(id));
        return true;
      }, startedOn: startedOn) ??
      false;

  /// Every record that can be read, as JSON by id.
  Future<Map<String, dynamic>> export() async => {
    for (final MapEntry(:key, :value) in (await getAll()).entries)
      key: toJson(value),
  };

  /// Reads [json], and returns the write that stores it.
  Future<void> Function() import(String id, Map<String, dynamic> json) {
    final record = fromJson(id, json);
    return () => put(id, record);
  }

  Future<Map<String, String>> _raw({ProfileStamp? startedOn}) async =>
      await store.run((boxes) async {
        final start = '$prefix:';
        return {
          for (final key in boxes.profile.keys.cast<String>())
            if (key.startsWith(start))
              key.substring(start.length): boxes.profile.get(key)!,
        };
      }, startedOn: startedOn) ??
      const {};

  T? _read(String id, String? stored) {
    if (stored == null) return null;
    try {
      return fromJson(id, jsonDecode(stored) as Map<String, dynamic>);
    } on Object catch (e, stack) {
      // Kept as it is: a newer build may be able to read it.
      _log.warning('Could not read ${_key(id)}', e, stack);
      return null;
    }
  }
}

extension SavedOrThrow on Future<bool> {
  /// For a user's action: fails where [JsonRecords] says it wrote nothing, so
  /// the screen can say so.
  Future<void> get orThrow async {
    if (!await this) throw StateError('The profile changed meanwhile');
  }
}

/// Backs up [records] as one file (seam S6). An import adds the archive's
/// records and replaces those with the same id, as upstream's does; records
/// only the device has stay.
class RecordsBackupContributor implements BackupContributor {
  static final _log = Logger('RecordsBackupContributor');

  /// Bumped only for a change an older build would misread.
  static const formatVersion = 1;

  final String fileName;
  final List<JsonRecords<dynamic>> records;

  /// The photos [records] show, as upstream's relative paths. Upstream's
  /// import puts every photo in the zip back.
  final Future<Iterable<String>> Function()? photos;

  const RecordsBackupContributor(this.fileName, this.records, {this.photos});

  @override
  Future<List<ArchiveFile>> exportFiles() async {
    final bytes = utf8.encode(
      jsonEncode({
        'version': formatVersion,
        'records': {
          for (final kind in records) kind.prefix: await kind.export(),
        },
      }),
    );
    return [
      ArchiveFile(fileName, bytes.length, bytes),
      for (final path in {...?await photos?.call()}) ?await _photo(path),
    ];
  }

  /// Null when the file is gone, which upstream's export passes over too.
  static Future<ArchiveFile?> _photo(String path) async {
    final relative = UserImageStorage.sanitizeRelative(path);
    if (relative == null) return null;
    final file = File(await UserImageStorage.absolutePath(relative));
    if (!await file.exists()) return null;
    final bytes = await file.readAsBytes();
    return ArchiveFile(relative, bytes.length, bytes);
  }

  @override
  Future<Future<void> Function()?> prepareImport(Archive archive) async {
    final file = archive.findFile(fileName);
    if (file == null) return null;
    final writes = decodeJsonObject(file, _read);
    return () async {
      for (final write in writes) {
        await write();
      }
      for (final store in {for (final kind in records) kind.store}) {
        store.announceReplaced();
      }
    };
  }

  /// Reads every record before anything is written, so a bad one stops the
  /// whole import.
  List<Future<void> Function()> _read(Map<String, dynamic> json) {
    final version = json['version'];
    if (version is! int) throw FormatException('No version', version);
    if (version > formatVersion) {
      _log.warning('Skipped $fileName of a newer version: $version');
      return const [];
    }
    final all = json['records'] as Map<String, dynamic>;
    return [
      for (final kind in records)
        for (final MapEntry(key: id, :value)
            in (all[kind.prefix] as Map<String, dynamic>? ?? const {}).entries)
          kind.import(id, value as Map<String, dynamic>),
    ];
  }
}
