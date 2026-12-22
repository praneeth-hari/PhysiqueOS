// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:logging/logging.dart';
import 'package:opennutritracker/core/data/dbo/tracked_day_dbo.dart';
import 'package:opennutritracker/core/utils/calc/day_boundary_calc.dart';
import 'package:opennutritracker/core/utils/extensions.dart';
import 'package:opennutritracker/features/settings/presentation/bloc/export_import_bloc.dart';
import 'package:opennutritracker/physiqueos/core/backup/backup_contributor.dart';
import 'package:opennutritracker/physiqueos/features/targets/data/target_repository.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_profile.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_snapshot.dart';

typedef _Backup = ({
  TargetProfile? profile,
  DateTime? cutOverDay,
  Map<String, TargetSnapshot> snapshots,
  Map<String, TargetDayType> marks,
});

/// The active profile's targets and day snapshots in upstream's JSON backup
/// (seam S6).
///
/// An import replaces the targets, as upstream's does with its goal settings:
/// a backup made without targets turns them off. Snapshots follow the day
/// rows: each row the archive brings replaces the device's, so the device's
/// snapshot of that day goes and the archive's, if any, takes its place. That
/// also holds for a backup from upstream or an older version, which has no
/// PhysiqueOS file: its days count as created by upstream. The archive's day
/// marks are added to the device's.
class TargetsBackupContributor implements BackupContributor {
  static const fileName = 'physiqueos/targets.json';

  /// Bumped only for a change an older build would misread.
  static const formatVersion = 1;

  static final _log = Logger('TargetsBackupContributor');

  final TargetRepository _targets;

  TargetsBackupContributor(this._targets);

  @override
  Future<List<ArchiveFile>> exportFiles() async {
    final cutOver = await _targets.getCutOverDay();
    final snapshots = await _targets.getSnapshots();
    final bytes = utf8.encode(
      jsonEncode({
        'version': formatVersion,
        if (cutOver != null) 'cutOverDay': DayBoundaryCalc.dayKeyOf(cutOver, 0),
        'profile': ?(await _targets.getProfile())?.toJson(),
        'snapshots': {
          for (final MapEntry(:key, :value) in snapshots.entries)
            key: value.toJson(),
        },
        'marks': {
          for (final MapEntry(:key, :value)
              in (await _targets.getDayMarks()).entries)
            key: value.name,
        },
      }),
    );
    return [ArchiveFile(fileName, bytes.length, bytes)];
  }

  @override
  Future<Future<void> Function()?> prepareImport(Archive archive) async {
    final rows = archive.findFile(ExportImportBloc.trackedDayJsonFileName);
    final importedDays = {
      if (rows != null)
        for (final row in decodeJsonList(rows, TrackedDayDBO.fromJson))
          row.day.toParsedDay(), // the key upstream stores the row under
    };
    final file = archive.findFile(fileName);
    final backup = file == null ? null : decodeJsonObject(file, _read);

    return () async {
      for (final day in importedDays) {
        final snapshot = backup?.snapshots[day];
        if (snapshot == null) {
          await _targets.deleteSnapshot(day);
        } else {
          await _targets.saveSnapshot(day, snapshot);
        }
      }
      if (backup == null) return;
      final profile = backup.profile;
      if (profile == null) {
        await _targets.deleteProfile();
      } else {
        await _targets.saveProfile(profile);
      }
      for (final MapEntry(:key, :value) in backup.marks.entries) {
        await _targets.saveDayMark(key, value);
      }
      if (backup.cutOverDay case final day?) {
        await _targets.recordCutOverDay(noLaterThan: day);
      }
    };
  }

  /// Null for a file of a newer version, which is skipped, not guessed at.
  static _Backup? _read(Map<String, dynamic> json) {
    final version = json['version'];
    if (version is! int) throw FormatException('No version', version);
    if (version > formatVersion) {
      _log.warning('Skipped targets of a newer version: $version');
      return null;
    }
    final profile = json['profile'];
    final cutOver = json['cutOverDay'];
    return (
      profile: profile == null
          ? null
          : TargetProfile.fromJson(profile as Map<String, dynamic>),
      cutOverDay: cutOver == null
          ? null
          : TargetRepository.parseDay(cutOver as String) ??
                (throw FormatException('Not a day', cutOver)),
      snapshots: {
        for (final MapEntry(:key, :value)
            in (json['snapshots'] as Map<String, dynamic>).entries)
          key: TargetSnapshot.fromJson(value as Map<String, dynamic>),
      },
      // Missing in backups made before 2026-12; a type this build does not
      // know is left out.
      marks: {
        for (final MapEntry(:key, :value)
            in (json['marks'] as Map<String, dynamic>? ?? const {}).entries)
          key: ?TargetDayType.values.asNameMap()[value as String],
      },
    );
  }
}
