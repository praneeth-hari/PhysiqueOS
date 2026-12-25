// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/utils/user_image_storage.dart';
import 'package:opennutritracker/physiqueos/core/utils/picture_draft.dart';

import '../../fake_path_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory folder;
  late File picked;

  // Without the phone's encoder the bytes are kept as they are.
  setUp(() async {
    folder = await useTemporaryAppFolder();
    picked = await File('${folder.path}/picked.jpg').writeAsString('new');
  });

  Future<String> store(String text) async {
    final source = await File('${folder.path}/s.jpg').writeAsString(text);
    return UserImageStorage.importFrom(
      kind: UserImageKind.meal,
      ownerId: 'soup',
      sourcePath: source.path,
    );
  }

  Map<String, String> files() => {
    for (final file in Directory(
      '${folder.path}/meal_images',
    ).listSync().cast<File>())
      file.uri.pathSegments.last: file.readAsStringSync(),
  };

  test('leaving without saving keeps the picture there was', () async {
    final stored = await store('old');
    for (final change in [
      (PictureDraft draft) => draft.pick(picked.path),
      (PictureDraft draft) => draft.remove(),
      (PictureDraft draft) async {
        await draft.pick(picked.path);
        await draft.remove();
      },
    ]) {
      final draft = PictureDraft(UserImageKind.meal, 'soup', stored);
      expect(draft.hasChanges, isFalse);
      await change(draft);
      expect(draft.hasChanges, isTrue);
      expect(files()['soup.webp'], 'old');
      await draft.drop();
      expect(files(), {'soup.webp': 'old'});
    }
  });

  test('saving puts the new picture in its place, without the credit of the '
      'old one', () async {
    final stored = await store('old');
    await UserImageStorage.writeCredit(
      stored,
      name: 'Someone',
      profileUrl: 'https://example.com',
    );
    final draft = PictureDraft(UserImageKind.meal, 'soup', stored);
    await draft.pick(picked.path);
    expect(draft.shown, isNot(stored));
    expect(draft.path, stored);
    await draft.save();
    await draft.drop();
    expect(files(), {'soup.webp': 'new'});
    expect(draft.shown, stored);
  });

  test('saving deletes a removed picture, and one with another name', () async {
    var draft = PictureDraft(UserImageKind.meal, 'soup', await store('old'));
    await draft.remove();
    expect(draft.path, isNull);
    await draft.save();
    expect(files(), isEmpty);

    draft = PictureDraft(UserImageKind.meal, 'stew', await store('old'));
    await draft.pick(picked.path);
    await draft.save();
    expect(files(), {'stew.webp': 'new'});
  });

  test('a first picture that is taken away again is no change', () async {
    final draft = PictureDraft(UserImageKind.meal, 'soup', null);
    await draft.pick(picked.path);
    expect(draft.hasChanges, isTrue);
    await draft.remove();
    expect(draft.hasChanges, isFalse);
    expect(files(), isEmpty);
  });
}
