// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:opennutritracker/core/domain/entity/profile_entity.dart';
import 'package:opennutritracker/core/domain/usecase/update_profile_usecase.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/physiqueos/features/you/profile_picture.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

import '../../fake_path_provider.dart';
import '../../physique_app.dart';

class _Profiles extends Fake implements UpdateProfileUsecase {
  final saved = ValueNotifier(
    ProfileEntity(
      id: 'mine',
      name: 'Hari',
      createdAt: DateTime(2026),
      boxSuffix: '_mine',
    ),
  );

  @override
  Future<void> updateProfile(ProfileEntity profile) async =>
      saved.value = profile;
}

void main() {
  testWidgets('the profile picture is chosen, changed and removed', (
    tester,
  ) async {
    final folder = (await tester.runAsync(useTemporaryAppFolder))!;
    final pictures = Directory('${folder.path}/profile_images')..createSync();
    List<String> kept() =>
        [for (final file in pictures.listSync()) file.uri.pathSegments.last]
          ..sort();
    // Of another profile, and one that upstream's page made.
    File('${pictures.path}/other.webp').writeAsStringSync('');
    File('${pictures.path}/mine.webp').writeAsStringSync('');

    final profiles = _Profiles();
    locator.registerSingleton<UpdateProfileUsecase>(profiles);
    addTearDown(locator.reset);
    // Keeping a picture takes several steps on disk.
    Future<void> tapAndWait(String id) async {
      await tester.tapId(id);
      await settleStorage(tester);
      await settleStorage(tester);
    }

    ImageSource? asked;
    var fails = false;
    await tester.pumpWidget(
      physiqueApp(
        Scaffold(
          body: ValueListenableBuilder(
            valueListenable: profiles.saved,
            builder: (_, profile, _) => ProfilePicture(
              profile,
              onChanged: () async {},
              pick: (source) async {
                asked = source;
                if (fails) throw StateError('no camera');
                final picked = File('${folder.path}/picked.webp');
                File('assets/physiqueos/body/front.webp').copySync(picked.path);
                return XFile(picked.path);
              },
            ),
          ),
        ),
      ),
    );
    expect(find.text('H'), findsOneWidget);
    await tester.tapId('you-picture');
    expect(find.bySemanticsIdentifier('photos-remove'), findsNothing);
    await tapAndWait('photos-gallery');
    expect(asked, ImageSource.gallery);
    final first = profiles.saved.value;
    expect(first.imagePath, 'profile_images/${kept().first}');
    expect(kept(), hasLength(2));
    expect(kept().last, 'other.webp');
    expect((first.name, first.boxSuffix), ('Hari', '_mine'));
    expect(find.text('H'), findsNothing);
    expect(File('${folder.path}/picked.webp').existsSync(), isFalse);

    await tester.tapId('you-picture');
    await tapAndWait('photos-camera');
    expect(asked, ImageSource.camera);
    final second = profiles.saved.value.imagePath;
    expect(second, isNot(first.imagePath));
    expect(kept(), [second!.split('/').last, 'other.webp']);

    fails = true;
    await tester.tapId('you-picture');
    await tapAndWait('photos-camera');
    expect(
      find.text(physiqueStringsFor(const Locale('en')).photosPickFailed),
      findsOneWidget,
    );
    expect(profiles.saved.value.imagePath, second);

    await tester.tapId('you-picture');
    await tapAndWait('photos-remove');
    expect(profiles.saved.value.imagePath, isNull);
    expect(kept(), ['other.webp']);
    expect(find.text('H'), findsOneWidget);
  });
}
