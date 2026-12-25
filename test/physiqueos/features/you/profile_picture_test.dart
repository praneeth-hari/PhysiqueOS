// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:opennutritracker/core/domain/entity/profile_entity.dart';
import 'package:opennutritracker/core/domain/usecase/get_profiles_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/update_profile_usecase.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/physiqueos/core/utils/profile_picture_files.dart';
import 'package:opennutritracker/physiqueos/features/you/profile_picture.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

import '../../fake_path_provider.dart';
import '../../physique_app.dart';

ProfileEntity _profile({String? imagePath}) => ProfileEntity(
  id: 'mine',
  name: 'Hari',
  createdAt: DateTime(2026),
  boxSuffix: '_mine',
  imagePath: imagePath,
);

class _Profiles extends Fake
    implements UpdateProfileUsecase, GetProfilesUsecase {
  final saved = ValueNotifier(_profile());

  @override
  ProfileEntity? getActiveProfile() => saved.value;

  @override
  Future<void> updateProfile(ProfileEntity profile) async =>
      saved.value = profile;
}

const _red = Color(0xFFFF0000);
const _blue = Color(0xFF0000FF);

/// A photo twice as wide as high: red on the left, blue on the right.
Future<Uint8List> _photograph() async {
  final recorder = ui.PictureRecorder();
  Canvas(recorder)
    ..drawRect(const Rect.fromLTWH(0, 0, 200, 200), Paint()..color = _red)
    ..drawRect(const Rect.fromLTWH(200, 0, 200, 200), Paint()..color = _blue);
  final image = await recorder.endRecording().toImage(400, 200);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  return data!.buffer.asUint8List();
}

typedef _Seen = ({int width, int height, Color Function(double, double) at});

Future<_Seen> _look(File file) async {
  final codec = await ui.instantiateImageCodec(await file.readAsBytes());
  final image = (await codec.getNextFrame()).image;
  final pixels = (await image.toByteData())!;
  return (
    width: image.width,
    height: image.height,
    at: (double x, double y) {
      final at =
          4 *
          ((y * image.height).floor() * image.width +
              (x * image.width).floor());
      return Color.fromARGB(
        pixels.getUint8(at + 3),
        pixels.getUint8(at),
        pixels.getUint8(at + 1),
        pixels.getUint8(at + 2),
      );
    },
  );
}

void main() {
  late Directory folder;
  late Directory pictures;
  late _Profiles profiles;
  late List<ImageSource> asked;
  late bool fails;

  List<String> kept() =>
      [for (final file in pictures.listSync()) file.uri.pathSegments.last]
        ..sort();

  /// Keeping a picture takes many steps on disk, each as long as it takes.
  Future<void> until(WidgetTester tester, bool Function() isSo) async {
    for (var i = 0; i < 100 && !isSo(); i++) {
      await settleStorage(tester);
    }
    expect(isSo(), isTrue);
    await settleStorage(tester);
  }

  bool isShown(String id) =>
      find.bySemanticsIdentifier(id).evaluate().isNotEmpty;

  Future<void> tapUntil(WidgetTester tester, String id, String next) async {
    await tester.tapId(id);
    await until(tester, () => isShown(next));
  }

  Future<void> show(WidgetTester tester, {double textScale = 1}) async {
    folder = (await tester.runAsync(useTemporaryAppFolder))!;
    pictures = Directory('${folder.path}/profile_images')..createSync();
    // Of another profile, and one that upstream's page made.
    File('${pictures.path}/other.webp').writeAsStringSync('');
    File('${pictures.path}/mine.webp').writeAsStringSync('');
    final photo = (await tester.runAsync(_photograph))!;
    profiles = _Profiles();
    asked = [];
    fails = false;
    locator.registerSingleton<UpdateProfileUsecase>(profiles);
    locator.registerSingleton<GetProfilesUsecase>(profiles);
    addTearDown(locator.reset);
    await tester.pumpWidget(
      physiqueApp(
        Scaffold(
          body: ValueListenableBuilder(
            valueListenable: profiles.saved,
            builder: (_, profile, _) => ProfilePicture(
              profile,
              onChanged: () async {},
              pick: (source) async {
                asked.add(source);
                if (fails) throw StateError('no camera');
                final picked = File('${folder.path}/picked.png');
                picked.writeAsBytesSync(photo);
                return XFile(picked.path);
              },
            ),
          ),
        ),
        textScale: textScale,
      ),
    );
  }

  Future<void> choose(WidgetTester tester) async {
    await tester.tapId('you-picture');
    await tapUntil(tester, 'photos-gallery', 'adjust-save');
  }

  /// From the large picture to the page that cuts another one.
  Future<void> change(WidgetTester tester) async {
    await tapUntil(tester, 'you-picture', 'picture-change');
    await tapUntil(tester, 'picture-change', 'photos-camera');
    await tapUntil(tester, 'photos-camera', 'adjust-save');
  }

  Future<void> save(WidgetTester tester) async {
    final before = profiles.saved.value.imagePath;
    await tester.tapId('adjust-save');
    await until(tester, () {
      final path = profiles.saved.value.imagePath;
      // The last thing it does is to delete the copies it made.
      return path != before && folder.listSync().whereType<File>().isEmpty;
    });
  }

  File fileOf(String path) => File('${folder.path}/$path');

  Future<_Seen> shown(WidgetTester tester) async => (await tester.runAsync(
    () => _look(fileOf(profiles.saved.value.imagePath!)),
  ))!;

  testWidgets('a photo is chosen, seen large, changed and removed', (
    tester,
  ) async {
    await show(tester);
    expect(find.text('H'), findsOneWidget);
    await choose(tester);
    expect(asked, [ImageSource.gallery]);
    expect(profiles.saved.value.imagePath, isNull);
    await save(tester);
    final first = profiles.saved.value;
    final path = first.imagePath!;
    expect(kept(), [
      ProfilePictureFiles.wholeOf(path).split('/').last,
      path.split('/').last,
      'other.webp',
    ]);
    expect((first.name, first.boxSuffix), ('Hari', '_mine'));
    expect(find.text('H'), findsNothing);
    expect(fileOf('picked.png').existsSync(), isFalse);
    expect(folder.listSync().whereType<File>(), isEmpty);

    // A tap shows it large.
    await tapUntil(tester, 'you-picture', 'picture-change');
    expect(find.byType(InteractiveViewer), findsOneWidget);
    expect(find.text('Hari'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await change(tester);
    await save(tester);
    expect(asked.last, ImageSource.camera);
    final second = profiles.saved.value.imagePath!;
    expect(second, isNot(path));
    expect(kept(), hasLength(3));
    expect(kept(), contains(second.split('/').last));

    // Neither a cancelled nor a failed one changes anything.
    await change(tester);
    await tester.tapId('adjust-cancel');
    expect(profiles.saved.value.imagePath, second);
    fails = true;
    await tapUntil(tester, 'you-picture', 'picture-change');
    await tapUntil(tester, 'picture-change', 'photos-camera');
    await tester.tapId('photos-camera');
    expect(
      find.text(physiqueStringsFor(const Locale('en')).photosPickFailed),
      findsOneWidget,
    );
    expect(profiles.saved.value.imagePath, second);
    // The message is gone after a while.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    await tapUntil(tester, 'you-picture', 'picture-remove');
    await tapUntil(tester, 'picture-remove', 'physique-confirm-delete');
    expect(profiles.saved.value.imagePath, second);
    await tester.tapId('physique-confirm-delete');
    await until(tester, () => kept().length == 1);
    expect(profiles.saved.value.imagePath, isNull);
    expect(kept(), ['other.webp']);
    expect(find.text('H'), findsOneWidget);
  });

  testWidgets('it is moved, zoomed and turned, also again later', (
    tester,
  ) async {
    await show(tester);
    await choose(tester);
    // The middle of the photo, as it opens.
    await save(tester);
    var seen = await shown(tester);
    expect((seen.width, seen.height), (200, 200));
    expect((seen.at(0.1, 0.5), seen.at(0.9, 0.5)), (_red, _blue));

    // The whole photo is still there: to the right, and its left side comes.
    Future<void> adjust() async {
      await tapUntil(tester, 'you-picture', 'picture-adjust');
      await tapUntil(tester, 'picture-adjust', 'adjust-save');
    }

    await adjust();
    await tester.drag(
      find.bySemanticsIdentifier('adjust-window'),
      const Offset(600, 0),
    );
    await tester.pumpAndSettle();
    await save(tester);
    seen = await shown(tester);
    expect((seen.at(0.1, 0.5), seen.at(0.9, 0.5)), (_red, _red));

    // Two fingers next to the window make it larger.
    await adjust();
    final stage = tester.getRect(find.bySemanticsIdentifier('adjust-window'));
    final one = await tester.startGesture(stage.topLeft + const Offset(20, 20));
    final two = await tester.startGesture(
      stage.topLeft + const Offset(80, 20),
      pointer: 7,
    );
    await two.moveBy(const Offset(30, 0));
    await two.moveBy(const Offset(30, 0));
    await one.up();
    await two.up();
    await tester.pumpAndSettle();
    expect(tester.widget<Slider>(find.byType(Slider)).value, closeTo(2, 0.5));
    await tester.tapId('adjust-cancel');

    // Five times as large, still around the middle.
    await adjust();
    final slider = find.byType(Slider);
    await tester.drag(slider, const Offset(900, 0));
    await tester.pumpAndSettle();
    expect(tester.widget<Slider>(slider).value, 5);
    await save(tester);
    seen = await shown(tester);
    expect(seen.width, 40);
    expect((seen.at(0.1, 0.5), seen.at(0.9, 0.5)), (_red, _blue));

    // A quarter to the right: what was left is at the top.
    await adjust();
    await tester.tapId('adjust-turn');
    // It cannot be moved until it is turned.
    await until(tester, () => tester.widget<Slider>(slider).onChanged != null);
    expect(tester.widget<Slider>(slider).value, 1);
    await save(tester);
    seen = await shown(tester);
    expect((seen.width, seen.height), (200, 200));
    expect((seen.at(0.5, 0.1), seen.at(0.5, 0.9)), (_red, _blue));

    // Of all that, one picture and its photo are left.
    expect(kept(), hasLength(3));
    final whole = ProfilePictureFiles.wholeOf(profiles.saved.value.imagePath!);
    final photo = (await tester.runAsync(() => _look(fileOf(whole))))!;
    expect((photo.width, photo.height), (400, 200));
  });

  testWidgets("a change on upstream's page leaves no old photo", (
    tester,
  ) async {
    await show(tester);
    await choose(tester);
    await save(tester);
    // What its editor does.
    fileOf(
      profiles.saved.value.imagePath!,
    ).copySync('${pictures.path}/mine.webp');
    profiles.saved.value = _profile(imagePath: 'profile_images/mine.webp');
    await tester.pump();
    await until(tester, () => kept().length == 2);
    expect(kept(), ['mine.webp', 'other.webp']);
  });

  testWidgets('both pages fit a small phone with large text', (tester) async {
    tester.view
      ..physicalSize = const Size(320, 568)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await show(tester, textScale: 2);
    await choose(tester);
    expect(find.byType(Slider), findsOneWidget);
    expect(tester.takeException(), isNull);
    await save(tester);
    await tapUntil(tester, 'you-picture', 'picture-remove');
    expect(tester.takeException(), isNull);
  });
}
