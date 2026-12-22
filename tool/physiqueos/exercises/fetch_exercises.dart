// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import 'exercise_pack.dart';

const _target = 'assets/physiqueos/exercises';

/// Puts the exercise pictures and instructions where the build bundles them.
/// Run before building the app; without them it has its own exercises only.
///
/// `dart run tool/physiqueos/exercises/fetch_exercises.dart [--from <clone>]`
Future<void> main(List<String> args) async {
  if (!Directory(_target).existsSync() ||
      !(args.isEmpty || (args.length == 2 && args.first == '--from'))) {
    stderr.writeln(
      'Run from the repository root: fetch_exercises.dart [--from <clone>]',
    );
    exitCode = 64;
    return;
  }
  final List<int>? Function(String path) read;
  if (args.isEmpty) {
    read = await _download();
  } else {
    read = (path) {
      final file = File('${args[1]}/$path');
      return file.existsSync() ? file.readAsBytesSync() : null;
    };
  }

  final source =
      jsonDecode(utf8.decode(_need(read, 'exercises.json')))
          as Map<String, dynamic>;
  final files = <String, List<int>>{
    libraryFile: utf8.encode(jsonEncode(convertLibrary(source))),
    for (final exercise
        in (source['exercises'] as List<dynamic>).cast<Map<String, dynamic>>())
      for (final path in pictureFiles(exercise))
        path.split('/').last: _need(read, path),
  };
  final found = packDigest(files);
  if (found != digest) {
    stderr.writeln('Not the pinned release: $found instead of $digest');
    exitCode = 1;
    return;
  }

  for (final file in Directory(_target).listSync().whereType<File>()) {
    final name = file.uri.pathSegments.last;
    if (name == libraryFile ||
        (name.endsWith('.webp') && !name.startsWith('own-'))) {
      file.deleteSync();
    }
  }
  files.forEach(
    (name, bytes) => File('$_target/$name').writeAsBytesSync(bytes),
  );
  stdout.writeln('${files.length} files written to $_target');
}

List<int> _need(List<int>? Function(String) read, String path) =>
    read(path) ?? (throw StateError('$path is not in the release'));

Future<List<int>? Function(String path)> _download() async {
  final client = HttpClient();
  try {
    final request = await client.getUrl(
      Uri.https('codeload.github.com', '/$repository/tar.gz/$commit'),
    );
    final response = await request.close();
    if (response.statusCode != 200) {
      throw HttpException('GitHub answered ${response.statusCode}');
    }
    final bytes = BytesBuilder(copy: false);
    await response.forEach(bytes.add);
    final archive = TarDecoder().decodeBytes(
      const GZipDecoder().decodeBytes(bytes.takeBytes()),
    );
    // Under a folder named after the commit.
    final files = {
      for (final file in archive.files)
        if (file.isFile) file.name.split('/').skip(1).join('/'): file,
    };
    return (path) => files[path]?.readBytes();
  } finally {
    client.close();
  }
}
