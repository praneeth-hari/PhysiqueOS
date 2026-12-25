// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:opennutritracker/physiqueos/features/cloud_backup/domain/cloud_failure.dart';

class DriveBackup {
  final String id;
  final DateTime savedAt;

  /// Which data it is from: each profile of each installation has its own, and
  /// writes only its own files. A fresh one can so never replace what was saved
  /// before it.
  final String source;

  /// The day it was made, such as `2026-12-25`.
  final String day;

  const DriveBackup({
    required this.id,
    required this.savedAt,
    required this.source,
    required this.day,
  });
}

/// Drive refused the key. A new one may work.
class DriveTokenRefused implements Exception {
  const DriveTokenRefused();
}

/// The app's backups in the user's Google Drive: zip files in a folder of their
/// own, which the user can see, download and delete there.
class DriveBackups {
  static const folderName = 'PhysiqueOS';
  static const _folderType = 'application/vnd.google-apps.folder';
  static const _zip = 'application/zip';
  static const _wait = Duration(seconds: 30);

  /// For the file itself, which can be large.
  static const _transferWait = Duration(minutes: 5);

  final http.Client _client;

  const DriveBackups(this._client);

  static Uri _uri(String path, [Map<String, String>? query]) =>
      Uri.https('www.googleapis.com', path, query);

  /// The address of the account the user chose.
  Future<String> email(String token) async {
    final json = await _json(
      _request(
        'GET',
        _uri('/drive/v3/about', {'fields': 'user(emailAddress)'}),
      ),
      token,
    );
    return (json['user'] as Map<String, dynamic>)['emailAddress'] as String;
  }

  /// Newest first.
  Future<List<DriveBackup>> list(String token) async {
    final json = await _json(
      _request(
        'GET',
        _uri('/drive/v3/files', {
          'q': _marked('backup'),
          'orderBy': 'modifiedTime desc',
          'pageSize': '100',
          'fields': 'files(id,modifiedTime,appProperties)',
        }),
      ),
      token,
    );
    return [
      for (final file in (json['files'] as List).cast<Map<String, dynamic>>())
        if (file['appProperties'] case final Map<String, dynamic> marks)
          DriveBackup(
            id: file['id'] as String,
            savedAt: DateTime.parse(file['modifiedTime'] as String).toLocal(),
            source: marks['source'] as String? ?? '',
            day: marks['day'] as String? ?? '',
          ),
    ];
  }

  /// Replaces the file [id], or makes a new one.
  Future<void> save(
    String token,
    Uint8List zip, {
    required String source,
    required String day,
    String? id,
  }) async {
    final start =
        _request(
            id == null ? 'POST' : 'PATCH',
            _uri('/upload/drive/v3/files${id == null ? '' : '/$id'}', {
              'uploadType': 'resumable',
              'fields': 'size',
            }),
          )
          ..headers['Content-Type'] = 'application/json; charset=UTF-8'
          ..headers['X-Upload-Content-Type'] = _zip
          ..headers['X-Upload-Content-Length'] = '${zip.length}'
          ..body = jsonEncode({
            'name': 'PhysiqueOS backup $day.zip',
            'appProperties': {
              'physiqueos': 'backup',
              'source': source,
              'day': day,
            },
            if (id == null) 'parents': [await _folder(token)],
          });
    final session = (await _send(start, token)).headers['location'];
    if (session == null) {
      throw const CloudFailure(CloudProblem.failed, 'Drive: no upload address');
    }
    final saved = await _json(
      _request('PUT', Uri.parse(session))
        ..headers['Content-Type'] = _zip
        ..bodyBytes = zip,
      token,
      wait: _transferWait,
    );
    if ('${saved['size']}' != '${zip.length}') {
      throw const CloudFailure(CloudProblem.failed, 'Drive: size differs');
    }
  }

  Future<Uint8List> download(String token, String id) async => (await _send(
    _request('GET', _uri('/drive/v3/files/$id', {'alt': 'media'})),
    token,
    wait: _transferWait,
  )).bodyBytes;

  Future<void> delete(String token, String id) =>
      _send(_request('DELETE', _uri('/drive/v3/files/$id')), token);

  Future<String> _folder(String token) async {
    final found = await _json(
      _request(
        'GET',
        _uri('/drive/v3/files', {
          'q': _marked('folder'),
          'fields': 'files(id)',
        }),
      ),
      token,
    );
    final folders = (found['files'] as List).cast<Map<String, dynamic>>();
    if (folders.firstOrNull case final folder?) return folder['id'] as String;
    final made = await _json(
      _request('POST', _uri('/drive/v3/files', {'fields': 'id'}))
        ..headers['Content-Type'] = 'application/json; charset=UTF-8'
        ..body = jsonEncode({
          'name': folderName,
          'mimeType': _folderType,
          'appProperties': {'physiqueos': 'folder'},
        }),
      token,
    );
    return made['id'] as String;
  }

  static String _marked(String kind) =>
      "appProperties has { key='physiqueos' and value='$kind' } "
      'and trashed = false';

  static http.Request _request(String method, Uri uri) =>
      http.Request(method, uri);

  Future<Map<String, dynamic>> _json(
    http.Request request,
    String token, {
    Duration wait = _wait,
  }) async {
    final response = await _send(request, token, wait: wait);
    try {
      return jsonDecode(utf8.decode(response.bodyBytes))
          as Map<String, dynamic>;
    } on Object {
      throw const CloudFailure(CloudProblem.failed, 'Drive: unknown answer');
    }
  }

  Future<http.Response> _send(
    http.Request request,
    String token, {
    Duration wait = _wait,
  }) async {
    request.headers['Authorization'] = 'Bearer $token';
    final http.Response response;
    try {
      response = await _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(wait);
    } on TimeoutException {
      throw const CloudFailure(CloudProblem.offline, 'Drive: no answer');
    } on http.ClientException {
      // Its text has the address, which can hold an upload key.
      throw const CloudFailure(CloudProblem.offline, 'Drive: not reached');
    } on IOException {
      throw const CloudFailure(CloudProblem.offline, 'Drive: not reached');
    }
    final status = response.statusCode;
    if (status >= 200 && status < 300) return response;
    if (status == 401) throw const DriveTokenRefused();
    final reasons = _reasons(response.body);
    throw CloudFailure(switch (reasons) {
      _ when reasons.contains('storageQuotaExceeded') => CloudProblem.driveFull,
      _ when reasons.contains('accessNotConfigured') => CloudProblem.notSetUp,
      _
          when reasons.contains('insufficientPermissions') ||
              reasons.contains('appNotAuthorizedToFile') =>
        CloudProblem.signInAgain,
      _ => CloudProblem.failed,
    }, 'Drive: $status ${reasons.join(' ')}');
  }

  /// Drive's own words for what went wrong, such as `storageQuotaExceeded`.
  static Set<String> _reasons(String body) {
    try {
      final error = (jsonDecode(body) as Map<String, dynamic>)['error'];
      final errors = (error as Map<String, dynamic>)['errors'] as List;
      return {
        for (final e in errors.cast<Map<String, dynamic>>())
          if (e['reason'] case final String reason
              when RegExp(r'^\w{1,60}$').hasMatch(reason))
            reason,
      };
    } on Object {
      return const {};
    }
  }
}
