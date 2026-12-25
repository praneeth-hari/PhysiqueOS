// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:logging/logging.dart';
import 'package:opennutritracker/core/utils/calc/day_boundary_calc.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/physiqueos/core/store/physique_store.dart';
import 'package:opennutritracker/physiqueos/features/cloud_backup/data/backup_file.dart';
import 'package:opennutritracker/physiqueos/features/cloud_backup/data/drive_access.dart';
import 'package:opennutritracker/physiqueos/features/cloud_backup/data/drive_backups.dart';
import 'package:opennutritracker/physiqueos/features/cloud_backup/domain/cloud_failure.dart';
import 'package:synchronized/synchronized.dart';
import 'package:uuid/uuid.dart';

typedef _Account = ({String email, bool withMealPictures});
typedef _Last = ({DateTime at, String print});

/// The user's backup in their own Google Drive, which they turn on by signing
/// in with Google. It happens by itself when they leave the app.
class CloudBackup extends ChangeNotifier with WidgetsBindingObserver {
  /// How many days of a profile are kept in Drive.
  static const keptDays = 7;

  /// Leaving the app again soon after does not send it all again.
  static const _pause = Duration(minutes: 15);

  /// Pictures are large, and the user may be on mobile data.
  static const _pauseWithPictures = Duration(days: 1);

  static const _accountKey = 'cloud-backup';
  static const _lastKey = 'cloud-backup-last';
  static const _sourceKey = 'cloud-backup-source';
  static final _log = Logger('CloudBackup');

  final DriveAccess _access;
  final DriveBackups _drive;
  final BackupFile _file;
  final PhysiqueStore _store;
  final Future<bool> Function() _hasUserData;
  final Future<bool> Function() _isSampleData;
  final Future<void> Function() _onRestored;
  final DateTime Function() _now;

  /// One at a time: two backups at once would make two files of one day.
  final _lock = Lock();

  _Account? _account;
  _Last? _last;
  String? _source;
  CloudProblem? _problem;
  int _running = 0;

  CloudBackup({
    required DriveAccess access,
    required DriveBackups drive,
    required BackupFile file,
    required PhysiqueStore store,
    required Future<bool> Function() hasUserData,
    required Future<bool> Function() isSampleData,
    required Future<void> Function() onRestored,
    DateTime Function() now = DateTime.now,
  }) : _access = access,
       _drive = drive,
       _file = file,
       _store = store,
       _hasUserData = hasUserData,
       _isSampleData = isSampleData,
       _onRestored = onRestored,
       _now = now;

  /// Null where PhysiqueOS is not registered, and where there is no Google
  /// window to sign in with.
  static CloudBackup? get instance =>
      locator.isRegistered<CloudBackup>() ? locator<CloudBackup>() : null;

  String? get email => _account?.email;
  bool get isSignedIn => _account != null;
  bool get withMealPictures => _account?.withMealPictures ?? false;

  /// When this profile was last saved from this phone.
  DateTime? get lastAt => _last?.at;

  bool isFromHere(DriveBackup backup) => backup.source == _source;

  /// Why the last try did not work, until one does.
  CloudProblem? get problem => _problem;
  bool get isBusy => _running > 0;

  /// Reads what is set on this phone, and makes up for a backup that did not
  /// get through.
  Future<void> catchUp() async {
    await _load();
    final last = _last;
    if (last == null || _now().difference(last.at) >= const Duration(days: 1)) {
      await backUpByItself();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) unawaited(backUpByItself());
  }

  /// Asks the user for a Google account. Returns the backups that are there.
  Future<List<DriveBackup>> signIn() => _run(() async {
    final before = _account;
    return _withToken(ask: true, (token) async {
      final email = await _drive.email(token);
      final backups = await _drive.list(token);
      await _saveAccount((
        email: email,
        withMealPictures: before?.withMealPictures ?? false,
      ));
      return backups;
    });
  });

  /// The backups stay in Drive.
  Future<void> signOut() => _lock.synchronized(() async {
    await _saveAccount(null);
    _problem = null;
    notifyListeners();
    try {
      await _access.signOut();
    } on Object catch (e) {
      _log.warning('Could not sign out at Google: ${e.runtimeType}');
    }
  });

  Future<void> setWithMealPictures(bool isOn) async {
    if (_account case final account?) {
      await _saveAccount((email: account.email, withMealPictures: isOn));
    }
  }

  /// Newest first.
  Future<List<DriveBackup>> backups() => _run(() => _withToken(_drive.list));

  /// Saves now, whether or not anything changed.
  Future<void> backUp() => _run(() => _backUp(onlyIfChanged: false));

  /// Quiet: a failure is only noted, for the page to show.
  Future<void> backUpByItself() async {
    if (!isSignedIn || isBusy) return;
    final last = _last;
    if (last != null &&
        _now().difference(last.at) <
            (withMealPictures ? _pauseWithPictures : _pause)) {
      return;
    }
    try {
      if (!await _hasUserData() || await _isSampleData()) return;
      await _run(() => _backUp(onlyIfChanged: true));
    } on Object catch (e) {
      // Already logged. The next time tries again.
      _log.fine('No backup this time: $e');
    }
  }

  /// Adds [backup] to what is on the phone.
  Future<void> restore(DriveBackup backup) => _run(() async {
    final zip = await _withToken((token) => _drive.download(token, backup.id));
    await _file.restore(zip);
    await _onRestored();
  });

  Future<void> _backUp({required bool onlyIfChanged}) async {
    final account = _account;
    if (account == null) throw const CloudFailure(CloudProblem.signInAgain);
    if (await _isSampleData()) {
      throw const CloudFailure(CloudProblem.sampleData);
    }
    final (:profile, :source) = await _here();
    final archive = await _file.collect(
      withMealPictures: account.withMealPictures,
    );
    if ((await _here()).profile != profile) {
      throw const CloudFailure(CloudProblem.failed, 'The profile changed');
    }
    final print = BackupFile.printOf(archive);
    if (onlyIfChanged && print == _last?.print) return;

    final zip = await BackupFile.zip(archive);
    final now = _now();
    final day = DayBoundaryCalc.dayKeyOf(now, 0);
    await _withToken((token) async {
      final own = [
        for (final backup in await _drive.list(token))
          if (backup.source == source) backup,
      ];
      final today = own.where((backup) => backup.day == day).firstOrNull;
      await _drive.save(token, zip, source: source, day: day, id: today?.id);
      if (today == null) await _tidy(token, own);
    });
    await _saveLast(profile, (at: now, print: print));
  }

  /// Deletes the oldest days of the same data. All other backups stay.
  Future<void> _tidy(String token, List<DriveBackup> earlier) async {
    for (final old in earlier.skip(keptDays - 1)) {
      try {
        await _drive.delete(token, old.id);
      } on Object catch (e) {
        _log.warning('Could not delete an old backup: $e');
      }
    }
  }

  Future<T> _run<T>(Future<T> Function() work) async {
    _running++;
    notifyListeners();
    try {
      final result = await _lock.synchronized(() => _guarded(work));
      _problem = null;
      return result;
    } on CloudFailure catch (e) {
      if (e.problem != CloudProblem.cancelled) {
        _problem = e.problem;
        _log.warning('$e');
      }
      rethrow;
    } finally {
      _running--;
      notifyListeners();
    }
  }

  static Future<T> _guarded<T>(Future<T> Function() work) async {
    try {
      return await work();
    } on CloudFailure {
      rethrow;
    } on DriveTokenRefused {
      throw const CloudFailure(CloudProblem.signInAgain);
    } on Object catch (e, stack) {
      _log.warning('Unexpected: ${e.runtimeType}', null, stack);
      throw CloudFailure(CloudProblem.failed, '${e.runtimeType}');
    }
  }

  /// With a key from Google, and a new one if Drive refuses the first.
  Future<T> _withToken<T>(
    Future<T> Function(String token) call, {
    bool ask = false,
  }) async {
    final token = await _token(ask: ask);
    try {
      return await call(token);
    } on DriveTokenRefused {
      await _access.forget(token);
      return call(await _token(ask: ask));
    }
  }

  Future<String> _token({required bool ask}) async =>
      await _access.token(email: _account?.email, ask: ask) ??
      (throw CloudFailure(
        ask ? CloudProblem.cancelled : CloudProblem.signInAgain,
      ));

  /// The active profile, and the mark its backups carry. Deleting all data
  /// deletes the mark too, so what is logged after it cannot replace the backups
  /// from before.
  Future<({String profile, String source})> _here() async {
    final here = await _store.run((boxes) async {
      var source = boxes.profile.get(_sourceKey);
      if (source == null) {
        source = const Uuid().v4();
        await boxes.profile.put(_sourceKey, source);
      }
      return (profile: boxes.suffix, source: source);
    });
    if (here == null) {
      throw const CloudFailure(CloudProblem.failed, 'The profile changed');
    }
    _source = here.source;
    return here;
  }

  Future<void> _load() async {
    final stored = await _store.run(
      (boxes) async => (
        boxes.global.get(_accountKey),
        boxes.profile.get(_lastKey),
        boxes.profile.get(_sourceKey),
      ),
    );
    if (stored == null) return;
    final (account, last, source) = stored;
    _source = source;
    _account = _read(
      account,
      (json) => (
        email: json['email'] as String,
        withMealPictures: json['mealPictures'] == true,
      ),
    );
    _last = _read(
      last,
      (json) => (
        at: DateTime.parse(json['at'] as String),
        print: json['print'] as String,
      ),
    );
    notifyListeners();
  }

  static T? _read<T>(String? stored, T Function(Map<String, dynamic>) read) {
    if (stored == null) return null;
    try {
      return read(jsonDecode(stored) as Map<String, dynamic>);
    } on Object catch (e) {
      _log.warning('Could not read a setting: ${e.runtimeType}');
      return null;
    }
  }

  Future<void> _saveAccount(_Account? account) async {
    await _store.run(
      (boxes) => account == null
          ? boxes.global.delete(_accountKey)
          : boxes.global.put(
              _accountKey,
              jsonEncode({
                'email': account.email,
                'mealPictures': account.withMealPictures,
              }),
            ),
    );
    _account = account;
    notifyListeners();
  }

  Future<void> _saveLast(String profile, _Last last) =>
      _store.run((boxes) async {
        if (boxes.suffix != profile) return;
        await boxes.profile.put(
          _lastKey,
          jsonEncode({'at': last.at.toIso8601String(), 'print': last.print}),
        );
        _last = last;
      });
}
