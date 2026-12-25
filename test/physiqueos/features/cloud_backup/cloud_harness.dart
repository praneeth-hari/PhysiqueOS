// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:opennutritracker/core/data/data_source/user_data_source.dart';
import 'package:opennutritracker/core/data/repository/config_repository.dart';
import 'package:opennutritracker/physiqueos/core/backup/profile_backup.dart';
import 'package:opennutritracker/physiqueos/features/cloud_backup/cloud_backup_locator.dart';
import 'package:opennutritracker/physiqueos/features/cloud_backup/data/backup_file.dart';
import 'package:opennutritracker/physiqueos/features/cloud_backup/data/drive_access.dart';
import 'package:opennutritracker/physiqueos/features/cloud_backup/data/drive_backups.dart';
import 'package:opennutritracker/physiqueos/features/cloud_backup/domain/cloud_backup.dart';
import 'package:opennutritracker/physiqueos/features/cloud_backup/domain/cloud_failure.dart';

import '../targets/goal_harness.dart';

typedef DriveFile = ({
  String name,
  Map<String, dynamic> marks,
  Uint8List bytes,
  DateTime at,
});

/// Google Drive as the app sees it: only files it made, over its real HTTP
/// calls.
class FakeDrive {
  final files = <String, DriveFile>{};
  final requests = <http.Request>[];
  final _uploads = <String, ({String? id, Map<String, dynamic> about})>{};
  DateTime Function() now = () => DateTime(2026, 10, 14, 13);
  final valid = {'token-1'};

  /// No network.
  bool isOffline = false;

  /// Drive's status and reason for every upload.
  (int, String)? refusesUpload;

  /// Loses the last byte of what is uploaded.
  bool isLossy = false;

  late final client = MockClient(_answer);
  int _ids = 0;

  List<DriveFile> get backups => [
    for (final file in files.values)
      if (file.marks['physiqueos'] == 'backup') file,
  ];

  int get uploads => requests.where((r) => r.method == 'PUT').length;

  static http.Response _json(Object? body, [int status = 200]) =>
      http.Response.bytes(utf8.encode(jsonEncode(body)), status);

  static http.Response error(int status, String reason) => _json({
    'error': {
      'code': status,
      'errors': [
        {'reason': reason, 'message': 'secret words'},
      ],
    },
  }, status);

  Future<http.Response> _answer(http.Request request) async {
    requests.add(request);
    if (isOffline) throw http.ClientException('no route', request.url);
    final token = request.headers['Authorization']?.split(' ').last;
    if (!valid.contains(token)) return error(401, 'authError');
    final path = request.url.path;
    final query = request.url.queryParameters;
    switch ((request.method, path)) {
      case ('GET', '/drive/v3/about'):
        return _json({
          'user': {'emailAddress': 'me@example.com'},
        });
      case ('GET', '/drive/v3/files'):
        final kind = RegExp(r"value='(\w+)'").firstMatch(query['q']!)![1];
        assert(query['q']!.contains('trashed = false'));
        final found =
            files.entries
                .where((file) => file.value.marks['physiqueos'] == kind)
                .toList()
              ..sort((a, b) => b.value.at.compareTo(a.value.at));
        return _json({
          'files': [
            for (final MapEntry(key: id, value: file) in found)
              {
                'id': id,
                'modifiedTime': file.at.toUtc().toIso8601String(),
                'appProperties': file.marks,
              },
          ],
        });
      case ('POST', '/drive/v3/files'):
        final about = jsonDecode(request.body) as Map<String, dynamic>;
        final id = 'folder-${_ids++}';
        _store(id, about, Uint8List(0));
        return _json({'id': id});
      case ('POST' || 'PATCH', _) when path.startsWith('/upload/'):
        if (refusesUpload case (final status, final reason)) {
          return error(status, reason);
        }
        final key = 'upload-${_ids++}';
        _uploads[key] = (
          id: request.method == 'PATCH' ? path.split('/').last : null,
          about: jsonDecode(request.body) as Map<String, dynamic>,
        );
        return http.Response(
          '',
          200,
          headers: {'location': 'https://www.googleapis.com/$key'},
        );
      case ('PUT', _):
        final upload = _uploads.remove(path.substring(1))!;
        var bytes = request.bodyBytes;
        if (isLossy) bytes = bytes.sublist(1);
        _store(upload.id ?? 'file-${_ids++}', upload.about, bytes);
        return _json({'size': '${bytes.length}'});
      case ('GET', _):
        assert(query['alt'] == 'media');
        return http.Response.bytes(files[path.split('/').last]!.bytes, 200);
      case ('DELETE', _):
        files.remove(path.split('/').last);
        return http.Response('', 204);
    }
    return error(404, 'notFound');
  }

  void _store(String id, Map<String, dynamic> about, Uint8List bytes) =>
      files[id] = (
        name: about['name'] as String,
        marks: about['appProperties'] as Map<String, dynamic>,
        bytes: bytes,
        at: now(),
      );
}

/// Google's window: [asked] each time it would have been shown.
class FakeAccess implements DriveAccess {
  String? next = 'token-1';
  CloudFailure? failure;
  final emails = <String?>[];
  final forgotten = <String>[];
  int asked = 0;

  /// The key after a refused one.
  String? renewed;

  @override
  Future<String?> token({String? email, required bool ask}) async {
    emails.add(email);
    if (ask) asked++;
    if (failure case final failure?) throw failure;
    return next;
  }

  @override
  Future<void> forget(String token) async {
    forgotten.add(token);
    next = renewed;
  }

  @override
  Future<void> signOut() async {}
}

/// A phone with the app on it, signed out.
class CloudPhone {
  final GoalHarness app;
  final FakeDrive drive;
  final access = FakeAccess();
  var now = DateTime(2026, 10, 14, 13);
  bool isSample = false;
  int restored = 0;
  late final users = UserDataSource(app.db);
  late CloudBackup cloud = open();

  CloudPhone(this.app, this.drive) {
    drive.now = () => now;
  }

  /// As after a new start of the app: nothing is remembered but what is stored.
  CloudBackup open() => CloudBackup(
    access: access,
    drive: DriveBackups(drive.client),
    file: BackupFile(
      ({required withMealPictures}) => app.exporter([
        ...cloudContributors(
          app.contributors,
          withMealPictures: withMealPictures,
        ),
        _profile,
      ]),
      (pickFile) => app.importer(pickFile, [
        ...cloudContributors(app.contributors, withMealPictures: true),
        _profile,
      ]),
    ),
    store: app.store,
    hasUserData: users.hasUserData,
    isSampleData: () async => isSample,
    onRestored: () async => restored++,
    now: () => now,
  );

  late final _profile = ProfileBackupContributor(
    users,
    ConfigRepository(app.configDataSource),
  );
}

/// The files in a saved backup.
Map<String, List<int>> unzip(Uint8List zip) => {
  for (final file in ZipDecoder().decodeBytes(zip).files)
    file.name: file.content as List<int>,
};
