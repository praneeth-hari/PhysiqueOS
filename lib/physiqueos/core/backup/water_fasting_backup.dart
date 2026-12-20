// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:archive/archive.dart';
import 'package:opennutritracker/core/data/data_source/water_intake_data_source.dart';
import 'package:opennutritracker/core/data/dbo/fasting_session_dbo.dart';
import 'package:opennutritracker/core/data/dbo/water_intake_dbo.dart';
import 'package:opennutritracker/features/fasting/data/data_source/fasting_data_source.dart';
import 'package:opennutritracker/physiqueos/core/backup/backup_contributor.dart';

/// Water log entries, which upstream's backup leaves out (plan AD-14).
/// Upserted by id, as upstream's data source stores them.
class WaterIntakeBackupContributor implements BackupContributor {
  static const fileName = 'user_water_intake.json';

  final WaterIntakeDataSource _dataSource;

  WaterIntakeBackupContributor(this._dataSource);

  @override
  Future<List<ArchiveFile>> exportFiles() async => [
    jsonListFile(fileName, [
      for (final entry in await _dataSource.allEntries()) entry.toJson(),
    ]),
  ];

  @override
  Future<Future<void> Function()?> prepareImport(Archive archive) async {
    final file = archive.findFile(fileName);
    if (file == null) return null;
    final entries = decodeJsonList(file, WaterIntakeDBO.fromJson);
    return () => _dataSource.addAllEntries(entries);
  }
}

/// Fasting sessions, which upstream's backup leaves out (plan AD-14).
/// Upserted by id, as upstream's data source stores them.
class FastingBackupContributor implements BackupContributor {
  static const fileName = 'user_fasting_sessions.json';

  final FastingDataSource _dataSource;

  FastingBackupContributor(this._dataSource);

  @override
  Future<List<ArchiveFile>> exportFiles() async => [
    jsonListFile(fileName, [
      for (final session in await _dataSource.allSessions()) session.toJson(),
    ]),
  ];

  @override
  Future<Future<void> Function()?> prepareImport(Archive archive) async {
    final file = archive.findFile(fileName);
    if (file == null) return null;
    final sessions = decodeJsonList(file, FastingSessionDBO.fromJson);
    return () async {
      for (final session in sessions) {
        await _dataSource.updateSession(session);
      }
    };
  }
}
