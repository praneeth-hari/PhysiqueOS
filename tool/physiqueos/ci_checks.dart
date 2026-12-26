// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.
//
// The PhysiqueOS checks that run in CI (`linux-checks`, after `just build`):
//
//   type IDs         docs/physiqueos/HIVE_TYPE_IDS.md
//   seam markers     docs/physiqueos/SEAMS.md
//   S1 order         registerPhysiqueOS after the last upstream registration,
//                    before ensureConfigInitialized
//   no assert        lib/physiqueos/core/di/ checks with if/throw only
//   Supabase (S10)   only sp_food_data_source.dart and the S10 block reference
//                    SupabaseClient / Supabase.instance / Supabase.initialize
//   release guard    (C1) release and iOS jobs never run on the fork
//   DI release mode  replaceLazySingleton still throws with asserts disabled
//   generated files  `just build` output equals the committed *.g.dart
//   strings          packages/physiqueos_l10n's generated files equal its ARB
//   food catalog     assets/physiqueos/catalog/ is valid, states its source and
//                    licence, and its ID lock only gains lines
//   ignored files    no PhysiqueOS file is matched by .gitignore
//
// Run from the repository root, with asserts off as in a release build:
//        dart run --no-enable-asserts tool/physiqueos/ci_checks.dart
//        ... --skip-generated   everything except the generated-files check
//
// Pure Dart (no Flutter imports), so `dart run` can execute it.
import 'dart:convert';
import 'dart:io';

import 'package:get_it/get_it.dart';
import 'package:opennutritracker/physiqueos/core/di/replace_lazy_singleton.dart';

import 'catalog/catalog_checks.dart';

const upstreamRepository = 'simonoppowa/OpenNutriTracker';
const repositoryGuard = "github.repository == '$upstreamRepository'";

/// Jobs that must never run outside upstream's repository (seam C1).
const guardedJobs = {
  '.github/workflows/default_workflow.yml': [
    'release-gate',
    'ios-build',
    'ios-podfile-lock-guard',
    'ios-integration-tests',
    'ios-integration-tests-retry',
    'ios-integration-tests-result',
    'ios-smoke-alarm',
  ],
  '.github/workflows/play-screenshots.yml': ['screenshots'],
  '.github/workflows/add-issues-to-projects.yml': ['roadmap', 'contributors'],
  '.github/workflows/policy-snapshot.yml': ['check', 'snapshot'],
};

/// Jobs that stay safe on the fork only because they require
/// `release-gate`, which is guarded.
const gatedReleaseJobs = [
  'ios-package',
  'ios-deploy',
  'android-package',
  'android-deploy',
  'github-release',
];

const _catalogPath = 'assets/physiqueos/catalog/indian_food_catalog.json';
const _catalogLockPath = 'assets/physiqueos/catalog/catalog_ids.txt';

const physiqueOSTypeIdMin = 200;
const physiqueOSTypeIdMax = 223;

/// PhysiqueOS-owned paths: never upstream files, so never seams.
const ownedPrefixes = [
  'lib/physiqueos/',
  'packages/physiqueos_l10n/',
  'test/physiqueos/',
  'tool/physiqueos/',
  'assets/physiqueos/',
  'docs/physiqueos/',
];

Future<void> main(List<String> args) async {
  if (!File('pubspec.yaml').existsSync() ||
      !File('docs/physiqueos/SEAMS.md').existsSync()) {
    stderr.writeln('Run from the repository root.');
    exit(2);
  }
  final errors = <String>[
    ...runStaticChecks(RepoFiles.load(Directory.current)),
    ...await checkDiReleaseMode(),
    ...await checkNothingOwnedIsIgnored(),
    ...await checkCatalogIdsKept(),
    if (!args.contains('--skip-generated')) ...[
      ...await checkGeneratedFiles(),
      ...await checkGeneratedStrings(),
    ],
  ];
  if (errors.isEmpty) {
    stdout.writeln('PhysiqueOS checks passed.');
    exit(0);
  }
  for (final error in errors) {
    stderr.writeln('✗ $error');
  }
  stderr.writeln('${errors.length} PhysiqueOS check(s) failed.');
  exit(1);
}

/// The repository text files the checks read, keyed by `/`-separated path
/// relative to the root.
class RepoFiles {
  final Map<String, String> files;

  const RepoFiles(this.files);

  static RepoFiles load(Directory root) {
    final files = <String, String>{};
    void add(File file) {
      final path = file.path
          .substring(root.path.length + 1)
          .replaceAll(r'\', '/');
      files[path] = file.readAsStringSync();
    }

    for (final dir in ['lib', 'android', '.github/workflows']) {
      final directory = Directory('${root.path}/$dir');
      if (!directory.existsSync()) continue;
      for (final entity in directory.listSync(recursive: true)) {
        if (entity is! File) continue;
        final p = entity.path.replaceAll(r'\', '/');
        if (p.contains('/build/') || p.contains('/.gradle/')) continue;
        if (RegExp(r'\.(dart|ya?ml|gradle|kts?|xml)$').hasMatch(p)) add(entity);
      }
    }
    for (final path in [
      'pubspec.yaml',
      'android/fastlane/Appfile',
      '.github/ISSUE_TEMPLATE/bug_report.yml',
      '.github/ISSUE_TEMPLATE/config.yml',
      '.github/ISSUE_TEMPLATE/question.yml',
      '.github/ISSUE_TEMPLATE/feature_request.yml',
      'test/features/settings/presentation/support/support_screen_test.dart',
      'test/unit_test/ai_architecture_doc_test.dart',
      'test/unit_test/ai_l10n_parity_test.dart',
      'test/unit_test/app_palette_on_accent_contrast_test.dart',
      'test/unit_test/export_import_bloc_failure_test.dart',
      'test/unit_test/health_connect_permissions_test.dart',
      'test/unit_test/privacy_policy_url_test.dart',
      'test/unit_test/water_goal_seed_test.dart',
      'integration_test/app_boot_test.dart',
      'docs/physiqueos/SEAMS.md',
      'docs/physiqueos/HIVE_TYPE_IDS.md',
      _catalogPath,
      _catalogLockPath,
    ]) {
      final file = File('${root.path}/$path');
      if (file.existsSync()) add(file);
    }
    return RepoFiles(files);
  }

  String read(String path) => files[path] ?? '';
}

List<String> runStaticChecks(RepoFiles repo) => [
  ...checkTypeIds(repo.files, repo.read('docs/physiqueos/HIVE_TYPE_IDS.md')),
  ...checkSeams(repo.files, repo.read('docs/physiqueos/SEAMS.md')),
  ...checkS1Order(repo.read('lib/core/utils/locator.dart')),
  ...checkNoAssert(repo.files),
  ...checkSupabaseReferences(repo.files),
  ...checkWorkflowGuards(repo.files),
  ...checkCatalog(repo.read(_catalogPath), repo.read(_catalogLockPath)),
];

// ---------------------------------------------------------------- type IDs

final _hiveType = RegExp(r'@HiveType\(\s*typeId:\s*(\d+)');

List<String> checkTypeIds(Map<String, String> files, String allocationDoc) {
  final errors = <String>[];
  final allocated = {
    for (final m in RegExp(
      r'^\|\s*(\d+)\s*\|',
      multiLine: true,
    ).allMatches(allocationDoc))
      int.parse(m.group(1)!),
  };
  final seen = <int, String>{};
  for (final entry in files.entries) {
    if (!entry.key.startsWith('lib/') || !entry.key.endsWith('.dart')) {
      continue;
    }
    final owned = entry.key.startsWith('lib/physiqueos/');
    for (final m in _hiveType.allMatches(entry.value)) {
      final id = int.parse(m.group(1)!);
      final previous = seen[id];
      if (previous != null) {
        errors.add(
          'Hive typeId $id is declared twice: $previous, ${entry.key}',
        );
      }
      seen[id] = entry.key;
      if (owned) {
        if (id < physiqueOSTypeIdMin || id > physiqueOSTypeIdMax) {
          errors.add(
            'Hive typeId $id in ${entry.key} is outside PhysiqueOS\'s '
            '$physiqueOSTypeIdMin–$physiqueOSTypeIdMax',
          );
        } else if (!allocated.contains(id)) {
          errors.add(
            'Hive typeId $id in ${entry.key} is not in '
            'docs/physiqueos/HIVE_TYPE_IDS.md',
          );
        }
      } else if (id >= physiqueOSTypeIdMin) {
        errors.add(
          'Upstream Hive typeId $id in ${entry.key} is in PhysiqueOS\'s '
          'range (≥ $physiqueOSTypeIdMin)',
        );
      }
    }
  }
  return errors;
}

// ------------------------------------------------------------ seam markers

class SeamRow {
  final String id;
  final bool active;
  final List<String> files;

  const SeamRow(this.id, this.active, this.files);
}

List<SeamRow> parseSeams(String seamsDoc) => [
  for (final m in RegExp(
    r'^\|\s*([A-Z]\d+[a-z]?)\s*\|\s*(active|planned)\s*\|([^|]*)\|',
    multiLine: true,
  ).allMatches(seamsDoc))
    SeamRow(m.group(1)!, m.group(2) == 'active', [
      for (final f in RegExp(r'`([^`]+)`').allMatches(m.group(3)!)) f.group(1)!,
    ]),
];

final _marker = RegExp(
  r'PhysiqueOS seam: ([A-Z]\d+[a-z]?(?:,\s*[A-Z]\d+[a-z]?)*)',
);

/// Marker IDs per upstream file.
Map<String, Set<String>> findMarkers(Map<String, String> files) {
  final markers = <String, Set<String>>{};
  for (final entry in files.entries) {
    if (ownedPrefixes.any(entry.key.startsWith)) continue;
    for (final m in _marker.allMatches(entry.value)) {
      markers
          .putIfAbsent(entry.key, () => {})
          .addAll(m.group(1)!.split(',').map((id) => id.trim()));
    }
  }
  return markers;
}

List<String> checkSeams(Map<String, String> files, String seamsDoc) {
  final rows = {for (final row in parseSeams(seamsDoc)) row.id: row};
  if (rows.isEmpty) return ['docs/physiqueos/SEAMS.md has no seam table'];
  final errors = <String>[];
  final markers = findMarkers(files);
  markers.forEach((path, ids) {
    for (final id in ids) {
      final row = rows[id];
      if (row == null) {
        errors.add('$path has a marker for seam $id, which SEAMS.md lacks');
      } else if (!row.active) {
        errors.add('$path has a marker for seam $id, which is still planned');
      } else if (!row.files.contains(path)) {
        errors.add('$path has a marker for seam $id but is not listed for it');
      }
    }
  });
  for (final row in rows.values) {
    for (final path in row.files) {
      if (!files.containsKey(path)) {
        errors.add('SEAMS.md lists $path for seam ${row.id}; no such file');
      } else if (row.active && !(markers[path]?.contains(row.id) ?? false)) {
        errors.add('Seam ${row.id} is active but $path has no marker for it');
      }
    }
  }
  return errors;
}

// ---------------------------------------------------------------- S1 order

final _registration = RegExp(
  r'\.(registerLazySingleton|registerSingleton|registerFactory|'
  r'registerSingletonAsync|registerLazySingletonAsync|registerFactoryParam)\b',
);

List<String> checkS1Order(String locator) {
  final lines = locator.split('\n');
  final s1 = [
    for (var i = 0; i < lines.length; i++)
      if (lines[i].contains('registerPhysiqueOS(')) i,
  ];
  if (s1.length != 1) {
    return [
      'lib/core/utils/locator.dart must call registerPhysiqueOS exactly once '
          '(found ${s1.length})',
    ];
  }
  final errors = <String>[];
  for (var i = s1.single + 1; i < lines.length; i++) {
    if (_registration.hasMatch(lines[i])) {
      errors.add(
        'locator.dart:${i + 1} registers after S1 (registerPhysiqueOS must '
        'follow the last upstream registration)',
      );
    }
  }
  final config = lines.indexWhere(
    (l) => l.contains('ensureConfigInitialized('),
  );
  if (config < 0) {
    errors.add('locator.dart no longer calls ensureConfigInitialized');
  } else if (config < s1.single) {
    errors.add(
      'locator.dart: registerPhysiqueOS must run before '
      'ensureConfigInitialized (line ${config + 1})',
    );
  }
  return errors;
}

// --------------------------------------------------------------- no assert

final _assert = RegExp(r'(^|[^\w.$])assert\s*\(');

List<String> checkNoAssert(Map<String, String> files) {
  final errors = <String>[];
  for (final entry in files.entries) {
    if (!entry.key.startsWith('lib/physiqueos/core/di/')) continue;
    final lines = entry.value.split('\n');
    for (var i = 0; i < lines.length; i++) {
      final code = lines[i].split('//').first;
      if (_assert.hasMatch(code)) {
        errors.add(
          '${entry.key}:${i + 1} uses assert; DI checks must use if/throw '
          'so release builds run them',
        );
      }
    }
  }
  return errors;
}

// ------------------------------------------------------ Supabase references

const _supabaseOwner =
    'lib/features/add_meal/data/data_sources/'
    'sp_food_data_source.dart';
final _supabaseUse = RegExp(
  r'\bSupabaseClient\b|\bSupabase\.(instance|initialize)\b',
);

List<String> checkSupabaseReferences(Map<String, String> files) {
  final errors = <String>[];
  for (final entry in files.entries) {
    if (!entry.key.startsWith('lib/') || !entry.key.endsWith('.dart')) {
      continue;
    }
    if (entry.key == _supabaseOwner) continue;
    final lines = entry.value.split('\n');
    final allowed = entry.key == 'lib/core/utils/locator.dart'
        ? _s10Block(lines)
        : null;
    for (var i = 0; i < lines.length; i++) {
      if (!_supabaseUse.hasMatch(lines[i].split('//').first)) continue;
      if (allowed != null && i >= allowed.$1 && i <= allowed.$2) continue;
      errors.add(
        '${entry.key}:${i + 1} references Supabase outside '
        'sp_food_data_source.dart and the S10 block',
      );
    }
  }
  return errors;
}

/// The line range of `if (supabaseConfigured) { … }` after the S10 marker.
(int, int)? _s10Block(List<String> lines) {
  final marker = lines.indexWhere((l) => l.contains('PhysiqueOS seam: S10'));
  if (marker < 0) return null;
  final start = lines.indexWhere(
    (l) => l.trim() == 'if (supabaseConfigured) {',
    marker,
  );
  if (start < 0) return null;
  var depth = 0;
  for (var i = start; i < lines.length; i++) {
    final code = lines[i].split('//').first;
    depth += '{'.allMatches(code).length - '}'.allMatches(code).length;
    if (depth == 0) return (start, i);
  }
  return null;
}

// ----------------------------------------------------------- release guard

/// The text of [job]'s block in [workflow], or null when it has none.
String? jobBlock(String workflow, String job) {
  final lines = workflow.split('\n');
  final start = lines.indexOf('  $job:');
  if (start < 0) return null;
  final end = lines.indexWhere((l) => RegExp(r'^  \S').hasMatch(l), start + 1);
  return lines.sublist(start + 1, end < 0 ? lines.length : end).join('\n');
}

/// [block]'s job-level `if:` expression without `${{ }}`, or null.
String? jobCondition(String block) {
  final lines = block.split('\n');
  final start = lines.indexWhere((l) => l.startsWith('    if:'));
  if (start < 0) return null;
  final parts = [lines[start].substring('    if:'.length).trim()];
  for (var i = start + 1; i < lines.length; i++) {
    if (!lines[i].startsWith('      ') && lines[i].trim().isNotEmpty) break;
    parts.add(lines[i].trim());
  }
  var text = parts.where((p) => p != '|' && p != '>-' && p != '>').join(' ');
  text = text.trim();
  if (text.startsWith(r'${{') && text.endsWith('}}')) {
    text = text.substring(3, text.length - 2).trim();
  }
  return text;
}

/// Whether [condition] is `a && b && …` with [term] as one of the terms,
/// so that [term] being false makes the whole condition false.
bool requiresTerm(String condition, String term) {
  final terms = <String>[];
  var depth = 0;
  var from = 0;
  for (var i = 0; i < condition.length; i++) {
    final c = condition[i];
    if (c == '(') depth++;
    if (c == ')') depth--;
    if (depth != 0 || i + 1 >= condition.length) continue;
    final pair = condition.substring(i, i + 2);
    if (pair == '||') return false;
    if (pair == '&&') {
      terms.add(condition.substring(from, i).trim());
      from = i + 2;
    }
  }
  terms.add(condition.substring(from).trim());
  return terms.contains(term);
}

final _releaseEnvironment = RegExp(r'release-(build|ship|publish)\b');

List<String> checkWorkflowGuards(Map<String, String> files) {
  final errors = <String>[];
  guardedJobs.forEach((path, jobs) {
    final workflow = files[path];
    if (workflow == null) {
      errors.add('$path is missing');
      return;
    }
    for (final job in jobs) {
      final block = jobBlock(workflow, job);
      final condition = block == null ? null : jobCondition(block);
      if (condition == null || !requiresTerm(condition, repositoryGuard)) {
        errors.add(
          '$path: job $job must require $repositoryGuard in its if: (C1)',
        );
      }
    }
  });
  const main = '.github/workflows/default_workflow.yml';
  for (final job in gatedReleaseJobs) {
    final block = jobBlock(files[main] ?? '', job);
    final condition = block == null ? null : jobCondition(block);
    if (block != null &&
        (condition == null ||
            !requiresTerm(
              condition,
              "needs.release-gate.result == 'success'",
            ))) {
      errors.add('$main: job $job must require release-gate success (C1)');
    }
  }
  // Any job, in any workflow, that selects a release environment must be
  // guarded itself or sit behind release-gate.
  for (final entry in files.entries) {
    if (!entry.key.startsWith('.github/workflows/')) continue;
    for (final m in RegExp(
      r'^  ([\w-]+):\s*$',
      multiLine: true,
    ).allMatches(entry.value)) {
      final block = jobBlock(entry.value, m.group(1)!)!;
      final environment = RegExp(
        r'^    environment:.*(\n      .*)*',
        multiLine: true,
      ).firstMatch(block);
      if (environment == null ||
          !_releaseEnvironment.hasMatch(environment.group(0)!)) {
        continue;
      }
      final condition = jobCondition(block) ?? '';
      if (!requiresTerm(condition, repositoryGuard) &&
          !requiresTerm(condition, "needs.release-gate.result == 'success'")) {
        errors.add(
          '${entry.key}: job ${m.group(1)} uses a release environment but is '
          'neither guarded to $upstreamRepository nor behind release-gate (C1)',
        );
      }
    }
  }
  return errors;
}

// --------------------------------------------------------- DI release mode

class _Probe {}

/// Exercises `replaceLazySingleton`'s refusals. In CI this runs under
/// `--no-enable-asserts`, which proves they do not depend on `assert`.
Future<List<String>> checkDiReleaseMode({bool requireAssertsOff = true}) async {
  var assertsOn = false;
  assert(assertsOn = true);
  if (assertsOn && requireAssertsOff) {
    return ['Run this tool with --no-enable-asserts (DI release-mode check)'];
  }
  final errors = <String>[];
  Future<void> expectRefusal(String what, GetIt locator) async {
    try {
      await replaceLazySingleton<_Probe>(locator, _Probe.new);
      errors.add('replaceLazySingleton accepted $what');
    } on StateError {
      // Refused, as it must be.
    }
  }

  await expectRefusal('an unregistered type', GetIt.asNewInstance());
  await expectRefusal(
    'a non-lazy singleton',
    GetIt.asNewInstance()..registerSingleton<_Probe>(_Probe()),
  );
  final resolved = GetIt.asNewInstance()..registerLazySingleton(_Probe.new);
  resolved<_Probe>();
  await expectRefusal('an already-resolved lazy singleton', resolved);

  final fresh = GetIt.asNewInstance()..registerLazySingleton(_Probe.new);
  final replacement = _Probe();
  await replaceLazySingleton<_Probe>(fresh, () => replacement);
  if (!identical(fresh<_Probe>(), replacement)) {
    errors.add('replaceLazySingleton did not install the replacement');
  }
  return errors;
}

// ------------------------------------------------------ ignored own files

const _exercisePack = 'assets/physiqueos/exercises/';

Future<List<String>> _lsFiles(List<String> args) async {
  final result = await Process.run('git', ['ls-files', ...args]);
  if (result.exitCode != 0) {
    throw StateError('git ls-files failed: ${result.stderr}');
  }
  return const LineSplitter().convert(result.stdout as String);
}

/// A PhysiqueOS file that `.gitignore` matches is silently left out of every
/// commit (upstream ignores `*.lock`, for one), so CI would run without it.
Future<List<String>> checkNothingOwnedIsIgnored() async => [
  ...checkIgnoredFiles(
    await _lsFiles([
      '--others',
      '--ignored',
      '--exclude-standard',
      '--',
      ...ownedPrefixes,
    ]),
  ),
  ...checkExercisePack(await _lsFiles(['--cached', '--', _exercisePack])),
];

/// The exercise pack is meant to be ignored.
List<String> checkIgnoredFiles(List<String> ignored) => [
  if (ignored.where((path) => !path.startsWith(_exercisePack)).toList()
      case final files when files.isNotEmpty)
    'PhysiqueOS files are git-ignored and would not be committed: '
        '${files.join(', ')}',
];

/// RepDB's licence forbids publishing its files, and this repository is public.
List<String> checkExercisePack(List<String> tracked) => [
  for (final path in tracked)
    if (!RegExp(
      r'^(\.gitignore|README\.md|own-[a-z0-9-]+\.webp)$',
    ).hasMatch(path.substring(_exercisePack.length)))
      '$path must not be committed (docs/physiqueos/WORKOUTS.md)',
];

// ------------------------------------------------------- catalog ID lock

/// The ID lock must keep every line of the lock on the branch being merged
/// into. A pull request's checkout has only its own commit, so CI fetches
/// that branch first; elsewhere the last fetched `origin/main` is used.
Future<List<String>> checkCatalogIdsKept({
  String? baseBranch,
  String directory = '.',
}) async {
  Future<ProcessResult> git(List<String> args) =>
      Process.run('git', args, workingDirectory: directory);

  final base = baseBranch ?? Platform.environment['GITHUB_BASE_REF'] ?? '';
  var ref = 'origin/main';
  if (base.isNotEmpty) {
    final fetch = await git(['fetch', '--quiet', '--depth=1', 'origin', base]);
    if (fetch.exitCode != 0) {
      return ['cannot fetch $base to compare catalog ids: ${fetch.stderr}'];
    }
    ref = 'FETCH_HEAD';
  } else if ((await git(['rev-parse', '--verify', '-q', ref])).exitCode != 0) {
    return const []; // No base to compare with; the pull request's run has.
  }
  final before = await git(['show', '$ref:$_catalogLockPath']);
  if (before.exitCode != 0) return const []; // Not on the base branch yet.
  return checkLockAppendOnly(
    before.stdout as String,
    File('$directory/$_catalogLockPath').readAsStringSync(),
  );
}

// --------------------------------------------------------- generated files

/// After `just build`: the regenerated `*.g.dart` (including
/// `lib/hive_registrar.g.dart`) must equal the committed files, and no new
/// one may be left uncommitted.
Future<List<String>> checkGeneratedFiles() async {
  Future<String> git(List<String> args) async {
    final result = await Process.run('git', args);
    if (result.exitCode != 0) {
      throw ProcessException('git', args, '${result.stderr}', result.exitCode);
    }
    return (result.stdout as String).trim();
  }

  final errors = <String>[];
  if ((await git(['ls-files', 'lib/hive_registrar.g.dart'])).isEmpty) {
    errors.add('lib/hive_registrar.g.dart is not committed');
  }
  final changed = await git(['diff', '--name-only', '--', '*.g.dart']);
  if (changed.isNotEmpty) {
    errors.add(
      'Generated files differ from `just build` output (regenerate, never '
      'hand-edit): ${changed.split('\n').join(', ')}',
    );
  }
  final untracked = await git([
    'ls-files',
    '--others',
    '--exclude-standard',
    '--',
    '*.g.dart',
  ]);
  if (untracked.isNotEmpty) {
    errors.add(
      'Generated files are not committed: ${untracked.split('\n').join(', ')}',
    );
  }
  return errors;
}

/// `flutter pub get` generates only the app's own strings, so PhysiqueOS's
/// are committed. Regenerates them and fails if that changes anything.
Future<List<String>> checkGeneratedStrings() async {
  const package = 'packages/physiqueos_l10n';
  final generated = Directory('$package/lib/generated');
  Map<String, String> read() => {
    if (generated.existsSync())
      for (final file in generated.listSync().whereType<File>())
        file.path: file.readAsStringSync(),
  };
  final before = read();
  final result = await Process.run(
    'flutter',
    ['gen-l10n'],
    workingDirectory: package,
    runInShell: Platform.isWindows,
  );
  if (result.exitCode != 0) {
    return ['`flutter gen-l10n` failed in $package: ${result.stderr}'];
  }
  final after = read();
  final changed = {
    ...before.keys,
    ...after.keys,
  }.where((path) => before[path] != after[path]);
  return [
    if (changed.isNotEmpty)
      'PhysiqueOS strings were not regenerated (run `flutter gen-l10n` in '
          '$package and commit): ${changed.join(', ')}',
  ];
}
