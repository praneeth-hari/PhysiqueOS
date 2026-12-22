// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.
//
// Builds the offline food catalog from a downloaded source release. See
// docs/physiqueos/CATALOG.md. Run from the repository root:
//
//   dart run tool/physiqueos/catalog/build_catalog.dart --from <dir> --preview <dir>
//       writes the catalog, ID lock and a report outside the repository
//   dart run tool/physiqueos/catalog/build_catalog.dart --from <dir> --publish
//       writes the app's assets; refused until release.json states the licence
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

import 'catalog_builder.dart';
import 'catalog_checks.dart';
import 'indb_source.dart';
import 'xlsx.dart';

const _here = 'tool/physiqueos/catalog';
const _assets = 'assets/physiqueos/catalog';
const catalogFile = 'indian_food_catalog.json';
const lockFile = 'catalog_ids.txt';

void main(List<String> args) {
  try {
    stdout.writeln(run(args, Directory.current));
  } on CatalogToolException catch (e) {
    stderr.writeln('✗ $e');
    exit(1);
  }
}

class CatalogToolException implements Exception {
  final String message;

  const CatalogToolException(this.message);

  @override
  String toString() => message;
}

/// Runs the tool in the repository at [root]; returns the summary.
String run(List<String> args, Directory root) {
  String? option(String name) {
    final i = args.indexOf(name);
    return i < 0 || i + 1 >= args.length ? null : args[i + 1];
  }

  final from = option('--from');
  final preview = option('--preview');
  final publish = args.contains('--publish');
  if (from == null || (preview == null) == !publish) {
    throw const CatalogToolException(
      'usage: --from <release dir> (--preview <dir> | --publish)',
    );
  }

  String read(String path) => File('${root.path}/$path').readAsStringSync();
  final release =
      jsonDecode(read('$_here/release.json')) as Map<String, dynamic>;

  final Directory out;
  if (publish) {
    final missing = missingSourceFields(release);
    if (missing.isNotEmpty) {
      throw CatalogToolException(
        'release.json does not state ${missing.join(', ')}. The data may not '
        'be published until its licence is confirmed.',
      );
    }
    out = Directory('${root.path}/$_assets');
  } else {
    // A preview may hold data that is not cleared for this public repository.
    out = Directory(preview!)..createSync(recursive: true);
    final inside = root.resolveSymbolicLinksSync();
    final target = out.resolveSymbolicLinksSync();
    if (target == inside ||
        target.startsWith('$inside${Platform.pathSeparator}')) {
      throw const CatalogToolException(
        'the preview folder must be outside the repository',
      );
    }
  }

  final files = <String, List<int>>{};
  for (final MapEntry(key: name, value: expected)
      in (release['files'] as Map<String, dynamic>).entries) {
    final file = File('$from/$name');
    if (!file.existsSync()) throw CatalogToolException('$name is not in $from');
    final bytes = file.readAsBytesSync();
    if ('${sha256.convert(bytes)}' != expected) {
      throw CatalogToolException('$name is not the pinned release');
    }
    files[name] = bytes;
  }

  final build = buildCatalog(
    release: release,
    foods: readIndb(
      readXlsx(files['INDB.xlsx']!),
      readXlsx(files['recipes.xlsx']!),
    ),
    curation: jsonDecode(read('$_here/curation.json')) as Map<String, dynamic>,
    searchWords: [
      for (final group in jsonDecode(read('$_here/search_words.json')) as List)
        (group as List).cast<String>(),
    ],
    lock: read('$_assets/$lockFile'),
  );
  final json = '${const JsonEncoder.withIndent(' ').convert(build.catalog)}\n';
  final errors = [
    ...checkCatalog(json, build.lock),
    ...checkLockAppendOnly(read('$_assets/$lockFile'), build.lock),
  ];
  // A preview is for looking at, so it only reports a missing licence.
  final blocking = publish
      ? errors
      : errors.where((e) => !e.contains('does not state its source'));
  if (blocking.isNotEmpty) {
    throw CatalogToolException(blocking.join('\n'));
  }

  File('${out.path}/$catalogFile').writeAsStringSync(json);
  File('${out.path}/$lockFile').writeAsStringSync(build.lock);
  if (!publish) {
    File('${out.path}/left_out.txt').writeAsStringSync(
      [
        for (final MapEntry(key: code, value: reason) in build.leftOut.entries)
          '$code\t$reason',
        '',
      ].join('\n'),
    );
  }
  final count = (build.catalog['foods'] as List).length;
  return '$count foods written to ${out.path}, '
      '${build.leftOut.length} left out.'
      '${errors.isEmpty ? '' : '\nNot publishable yet: ${errors.join('; ')}'}';
}
