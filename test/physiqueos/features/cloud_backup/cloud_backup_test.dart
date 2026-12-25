// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in_platform_interface/google_sign_in_platform_interface.dart';
import 'package:logging/logging.dart';
import 'package:opennutritracker/core/domain/entity/body_weight_unit_entity.dart';
import 'package:opennutritracker/core/data/repository/config_repository.dart';
import 'package:opennutritracker/core/data/repository/user_repository.dart';
import 'package:opennutritracker/physiqueos/features/cloud_backup/data/backup_file.dart';
import 'package:opennutritracker/physiqueos/features/cloud_backup/data/drive_access.dart';
import 'package:opennutritracker/physiqueos/features/cloud_backup/domain/cloud_failure.dart';
import 'package:opennutritracker/physiqueos/features/photos/data/meal_photo_repository.dart';
import 'package:opennutritracker/physiqueos/features/photos/data/photo_files.dart';
import 'package:opennutritracker/physiqueos/features/photos/data/photo_repository.dart';
import 'package:opennutritracker/physiqueos/features/photos/domain/meal_photo.dart';
import 'package:opennutritracker/physiqueos/features/photos/domain/progress_photo.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/workout_repository.dart';

import '../../../helpers/hive_test_setup.dart';
import '../../fake_path_provider.dart';
import '../targets/goal_harness.dart';
import '../workouts/workout_test.dart' show bench, done, session;
import 'cloud_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeDrive drive;
  late CloudPhone phone;
  late Directory dir;

  Future<CloudPhone> newPhone() async {
    final app = await GoalHarness.create(physiqueOS: true);
    app.contributors.addAll([
      WorkoutRepository(app.store).backup,
      PhotoRepository(app.store).backup,
      MealPhotoRepository(app.store).backup,
    ]);
    return CloudPhone(app, drive);
  }

  Matcher failsWith(CloudProblem problem) =>
      throwsA(isA<CloudFailure>().having((e) => e.problem, 'problem', problem));

  Future<void> logWorkout(String id) =>
      WorkoutRepository(phone.app.store).saveSession(
        session(id, {
          bench: [done(60, 8)],
        }),
      );

  setUpAll(registerHiveAdaptersOnce);
  setUp(() async {
    dir = await useTemporaryAppFolder();
    drive = FakeDrive();
    phone = await newPhone();
  });
  tearDown(() => phone.app.dispose());

  test('nothing leaves the phone before the user signs in', () async {
    await phone.cloud.catchUp();
    phone.cloud.didChangeAppLifecycleState(AppLifecycleState.paused);
    await pumpEventQueue();
    expect(drive.requests, isEmpty);
    expect(phone.access.emails, isEmpty);
    await expectLater(
      phone.cloud.backUp(),
      failsWith(CloudProblem.signInAgain),
    );
    expect(drive.requests, isEmpty);
  });

  test('a new phone gets everything back, the profile too', () async {
    final user = await phone.app.getUser.getUserData();
    user.targetWeightKg = 74;
    await phone.users.saveUserData(
      (await phone.users.getUserData())..targetWeightKg = 74,
    );
    await ConfigRepository(
      phone.app.configDataSource,
    ).setConfigBodyWeightUnit(BodyWeightUnit.lb);
    await logWorkout('s');
    await phone.app.logMeal(GoalHarness.day);
    expect(await phone.cloud.signIn(), isEmpty);
    expect(phone.cloud.email, 'me@example.com');
    await phone.cloud.backUp();
    expect(phone.cloud.lastAt, phone.now);
    expect(drive.backups.single.name, 'PhysiqueOS backup 2026-10-14.zip');

    await phone.app.dispose();
    phone = await newPhone();
    await phone.app.db.userBox.clear();
    final found = await phone.cloud.signIn();
    expect(phone.cloud.isFromHere(found.single), isFalse);
    await phone.cloud.restore(found.single);

    expect(phone.restored, 1);
    final back = await phone.app.getUser.getUserData();
    expect(back.birthday, user.birthday);
    expect(back.heightCM, user.heightCM);
    expect(back.weightKG, user.weightKG);
    expect(back.gender, user.gender);
    expect(back.goal, user.goal);
    expect(back.pal, user.pal);
    expect(back.targetWeightKg, 74);
    final config = await ConfigRepository(
      phone.app.configDataSource,
    ).getConfig();
    expect(config.bodyWeightUnit, BodyWeightUnit.lb);
    expect(
      (await WorkoutRepository(phone.app.store).getSessions()).single.id,
      's',
    );
    expect(phone.app.db.trackedDayBox, isNotEmpty);
  });

  test('a restore leaves the profile set on this phone alone', () async {
    await phone.cloud.signIn();
    await phone.cloud.backUp();
    await phone.users.saveUserData(
      (await phone.users.getUserData())..weightKG = 71,
    );
    await phone.cloud.restore((await phone.cloud.backups()).single);
    expect((await phone.users.getUserData()).weightKG, 71);
  });

  test('progress photos never go, meal pictures only if wanted', () async {
    final taken = File('${dir.path}/taken.jpg');
    await taken.writeAsString('taken');
    final files = PhotoFiles(encode: (path) => File(path).readAsBytes());
    final photos = PhotoRepository(phone.app.store, files);
    await photos.add(
      ProgressPhoto(
        id: 'private',
        day: GoalHarness.day,
        angle: PhotoAngle.front,
      ),
      taken.path,
    );
    // Even with the switch for the user's own backup file on.
    await photos.setInBackup(true);
    await MealPhotoRepository(phone.app.store, files).add(
      MealPhoto(id: 'lunch', day: GoalHarness.day, meal: 'lunch'),
      taken.path,
    );
    List<String> pictures() => [
      for (final name in unzip(drive.backups.single.bytes).keys)
        if (name.contains('photo') || name.endsWith('.webp')) name,
    ];
    await phone.cloud.signIn();
    await phone.cloud.backUp();
    expect(pictures(), isEmpty);
    await phone.cloud.setWithMealPictures(true);
    await phone.cloud.backUp();
    expect(pictures(), [
      'physiqueos/meal_photos.json',
      'physiqueos/meal_photos/lunch.webp',
    ]);

    expect(
      BackupFile.mayLeavePhone(
        '${PhotoBackupContributor.prefix}/a.webp',
        withMealPictures: true,
      ),
      isFalse,
    );
    expect(
      BackupFile.mayLeavePhone(
        PhotoBackupContributor.fileName,
        withMealPictures: true,
      ),
      isFalse,
    );
    for (final name in [
      '${MealPhotoBackupContributor.prefix}/a.webp',
      MealPhotoBackupContributor.fileName,
      'meal_images/own.webp',
      'recipe_images/r.webp',
    ]) {
      expect(
        BackupFile.mayLeavePhone(name, withMealPictures: false),
        isFalse,
        reason: name,
      );
      expect(
        BackupFile.mayLeavePhone(name, withMealPictures: true),
        isTrue,
        reason: name,
      );
    }
    // Nothing unknown gets out.
    expect(
      BackupFile.mayLeavePhone('new_folder/x.webp', withMealPictures: true),
      isFalse,
    );
  });

  test('saves by itself on leaving the app, if anything changed', () async {
    await phone.cloud.signIn();
    Future<void> leave() async {
      phone.cloud.didChangeAppLifecycleState(AppLifecycleState.paused);
      do {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      } while (phone.cloud.isBusy);
    }

    await leave();
    expect(drive.uploads, 1);

    // Too soon.
    await logWorkout('a');
    await leave();
    expect(drive.uploads, 1);

    phone.now = phone.now.add(const Duration(minutes: 20));
    await leave();
    expect(drive.uploads, 2);
    // One file a day.
    expect(drive.backups, hasLength(1));

    // Nothing new, also after a new start.
    phone
      ..now = phone.now.add(const Duration(days: 2))
      ..cloud = phone.open();
    await phone.cloud.catchUp();
    expect(phone.cloud.lastAt, isNotNull);
    expect(drive.uploads, 2);

    await logWorkout('b');
    await phone.cloud.catchUp();
    expect(drive.uploads, 3);
    expect(drive.backups, hasLength(2));
    // It never showed Google's window by itself.
    expect(phone.access.asked, 1);
    expect(phone.access.emails.last, 'me@example.com');
  });

  test('keeps seven days, and all of an earlier installation', () async {
    await phone.cloud.signIn();
    await phone.cloud.backUp();
    await phone.app.dispose();
    phone = await newPhone();
    await phone.cloud.signIn();
    for (var day = 1; day <= 9; day++) {
      phone.now = DateTime(2026, 10, 14 + day, 9);
      await phone.cloud.backUp();
    }
    final own = await phone.cloud.backups();
    expect(own, hasLength(8));
    expect(own.where(phone.cloud.isFromHere), hasLength(7));
    expect(own.first.day, '2026-10-23');
    expect(own.last.day, '2026-10-14');
  });

  test('after deleting all data the earlier backups stay', () async {
    await logWorkout('s');
    await phone.cloud.signIn();
    await phone.cloud.backUp();
    await phone.app.store.clearActiveProfile();
    await phone.cloud.catchUp();
    // The same day, with nothing in it any more.
    await phone.cloud.backUp();
    expect(drive.backups, hasLength(2));
    final sessions = [
      for (final backup in drive.backups)
        utf8.decode(unzip(backup.bytes)['physiqueos/workouts.json']!),
    ];
    expect(sessions.first, contains('"s"'));
    expect(sessions.last, isNot(contains('"s"')));
  });

  test('each profile has its own backups', () async {
    await phone.cloud.signIn();
    await phone.cloud.backUp();
    await phone.app.switchTo('_b');
    await phone.cloud.catchUp();
    // It has no user yet, so there is nothing to save.
    expect(phone.cloud.lastAt, isNull);
    expect(drive.backups, hasLength(1));
    await UserRepository(phone.users).updateUserData(GoalHarness.user);
    await phone.cloud.catchUp();
    expect(drive.backups, hasLength(2));
  });

  test('sample data is not saved', () async {
    await phone.cloud.signIn();
    phone.isSample = true;
    await phone.cloud.catchUp();
    expect(drive.uploads, 0);
    await expectLater(phone.cloud.backUp(), failsWith(CloudProblem.sampleData));
  });

  test('a key Drive refuses is replaced once', () async {
    await phone.cloud.signIn();
    drive.valid
      ..clear()
      ..add('token-2');
    phone.access.renewed = 'token-2';
    await phone.cloud.backUp();
    expect(phone.access.forgotten, ['token-1']);
    expect(drive.backups, hasLength(1));

    // Access was taken back: Google has no key without asking.
    drive.valid.clear();
    phone.access.renewed = null;
    await expectLater(
      phone.cloud.backUp(),
      failsWith(CloudProblem.signInAgain),
    );
    expect(phone.cloud.problem, CloudProblem.signInAgain);
    expect(phone.cloud.isSignedIn, isTrue);
  });

  test('signing in gets past an old key Drive refuses', () async {
    drive.valid
      ..clear()
      ..add('token-2');
    phone.access.renewed = 'token-2';
    await phone.cloud.signIn();
    expect(phone.cloud.email, 'me@example.com');
    expect(phone.access.forgotten, ['token-1']);
    expect(phone.access.asked, 2);

    // And stops if the new one is refused too.
    await phone.cloud.signOut();
    drive.valid.clear();
    await expectLater(
      phone.cloud.signIn(),
      failsWith(CloudProblem.signInAgain),
    );
    expect(phone.cloud.isSignedIn, isFalse);
  });

  test('says what went wrong, and keeps the last good backup', () async {
    await phone.cloud.signIn();
    await phone.cloud.backUp();
    final saved = drive.backups.single;
    final lastAt = phone.cloud.lastAt;
    phone.now = phone.now.add(const Duration(hours: 1));

    drive.isOffline = true;
    await expectLater(phone.cloud.backUp(), failsWith(CloudProblem.offline));
    drive.isOffline = false;
    for (final (status, reason, problem) in [
      (403, 'storageQuotaExceeded', CloudProblem.driveFull),
      (403, 'accessNotConfigured', CloudProblem.notSetUp),
      (403, 'insufficientPermissions', CloudProblem.signInAgain),
      (500, 'backendError', CloudProblem.failed),
    ]) {
      drive.refusesUpload = (status, reason);
      await expectLater(phone.cloud.backUp(), failsWith(problem));
      expect(phone.cloud.problem, problem);
    }
    drive.refusesUpload = null;
    expect(drive.backups.single.bytes, saved.bytes);
    expect(phone.cloud.lastAt, lastAt);

    drive.isLossy = true;
    await expectLater(phone.cloud.backUp(), failsWith(CloudProblem.failed));
    expect(phone.cloud.lastAt, lastAt);
    drive.isLossy = false;
    await phone.cloud.backUp();
    expect(phone.cloud.problem, isNull);
  });

  test('a file that is no backup changes nothing', () async {
    await phone.cloud.signIn();
    await phone.cloud.backUp();
    final id = drive.files.keys.firstWhere((id) => id.startsWith('file'));
    final file = drive.files[id]!;
    drive.files[id] = (
      name: file.name,
      marks: file.marks,
      bytes: utf8.encode('not a zip'),
      at: file.at,
    );
    await expectLater(
      phone.cloud.restore((await phone.cloud.backups()).single),
      failsWith(CloudProblem.unreadable),
    );
    expect(phone.restored, 0);
  });

  test('signing out stops it, and leaves the backups', () async {
    await phone.cloud.signIn();
    await phone.cloud.backUp();
    await phone.cloud.signOut();
    expect(phone.cloud.isSignedIn, isFalse);
    phone.now = phone.now.add(const Duration(days: 3));
    await logWorkout('s');
    phone.cloud = phone.open();
    await phone.cloud.catchUp();
    expect(drive.uploads, 1);
    // Signing in again goes on with the same backups.
    final found = await phone.cloud.signIn();
    expect(phone.cloud.isFromHere(found.single), isTrue);
  });

  test('nothing private gets into the log', () async {
    final log = <String>[];
    final sub = Logger.root.onRecord.listen(
      (r) => log.add('${r.message} ${r.error ?? ''}'),
    );
    addTearDown(sub.cancel);
    await phone.cloud.signIn();
    drive.refusesUpload = (403, 'storageQuotaExceeded');
    await expectLater(phone.cloud.backUp(), throwsA(isA<CloudFailure>()));
    drive.isOffline = true;
    await expectLater(phone.cloud.backUp(), throwsA(isA<CloudFailure>()));
    expect(log, isNotEmpty);
    for (final line in log) {
      expect(line, isNot(contains('me@example.com')));
      expect(line, isNot(contains('token-1')));
      expect(line, isNot(contains('https://')));
      expect(line, isNot(contains('secret words')));
    }
    // Nor into the address of a request.
    for (final request in drive.requests) {
      expect('${request.url}', isNot(contains('token-1')));
      expect('${request.url}', isNot(contains('example.com')));
    }
  });

  test('knows what Google says', () {
    CloudProblem problem(
      String? text, [
      GoogleSignInExceptionCode code = GoogleSignInExceptionCode.unknownError,
    ]) => GoogleDriveAccess.problemOf(
      GoogleSignInException(code: code, description: text),
    );
    expect(
      problem(
        'SDK reported an exception: 16: [28444] Developer console is not set '
        'up correctly.',
      ),
      CloudProblem.notSetUp,
    );
    expect(problem('Authorization failed: 10: '), CloudProblem.notSetUp);
    expect(
      problem('SDK reported an exception: 16: Cancelled by user.'),
      CloudProblem.cancelled,
    );
    expect(
      problem(null, GoogleSignInExceptionCode.canceled),
      CloudProblem.cancelled,
    );
    expect(
      problem('Authorization failed: 7: NETWORK_ERROR'),
      CloudProblem.offline,
    );
    expect(problem('Authorization failed: 8: '), CloudProblem.failed);
    expect(problem(null), CloudProblem.failed);
  });
}
