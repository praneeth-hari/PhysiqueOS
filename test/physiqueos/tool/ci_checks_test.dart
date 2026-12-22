// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../../tool/physiqueos/ci_checks.dart';

const _seams = '''
| ID | Status | Files | Change | Milestone |
|---|---|---|---|---|
| S1 | active | `lib/core/utils/locator.dart` | x | M0b |
| S6 | active | `lib/a.dart`, `lib/core/utils/locator.dart` | x | M0b |
| S2 | planned | `lib/b.dart` | x | M2 |
''';

const _workflow = r'''
jobs:
  release-gate:
    # PhysiqueOS seam: C1
    if: |
      github.repository == 'simonoppowa/OpenNutriTracker' &&
      github.ref == 'refs/heads/main' &&
      (github.event_name == 'push' || github.event_name == 'workflow_dispatch')
    runs-on: ubuntu-latest

  ios-build:
    if: ${{ github.repository == 'simonoppowa/OpenNutriTracker' && !cancelled() }}

  ios-integration-tests-retry:
    if: >-
      ${{ github.repository == 'simonoppowa/OpenNutriTracker'
      && !cancelled() }}

  android-deploy:
    if: |
      !cancelled() &&
      needs.release-gate.result == 'success'
    environment: release-ship
''';

void main() {
  group('type IDs', () {
    const doc = '| ID | Type |\n|---|---|\n| 200 | TargetProfile |\n';

    test('upstream IDs below 200 and allocated PhysiqueOS IDs pass', () {
      expect(
        checkTypeIds({
          'lib/core/a.dart': '@HiveType(typeId: 23)',
          'lib/physiqueos/b.dart': '@HiveType(typeId: 200)',
        }, doc),
        isEmpty,
      );
    });

    test('duplicates fail', () {
      expect(
        checkTypeIds({
          'lib/core/a.dart': '@HiveType(typeId: 5)',
          'lib/core/b.dart': '@HiveType(typeId: 5)',
        }, doc),
        [contains('declared twice')],
      );
    });

    test('a PhysiqueOS ID outside 200–223 fails', () {
      expect(
        checkTypeIds({'lib/physiqueos/b.dart': '@HiveType(typeId: 24)'}, doc),
        [contains('outside')],
      );
      expect(
        checkTypeIds({'lib/physiqueos/b.dart': '@HiveType(typeId: 224)'}, doc),
        [contains('outside')],
      );
    });

    test('an upstream ID of 200 or more fails', () {
      expect(checkTypeIds({'lib/core/a.dart': '@HiveType(typeId: 200)'}, doc), [
        contains('Upstream Hive typeId 200'),
      ]);
    });

    test('a PhysiqueOS ID missing from the allocation table fails', () {
      expect(
        checkTypeIds({'lib/physiqueos/b.dart': '@HiveType(typeId: 201)'}, doc),
        [contains('HIVE_TYPE_IDS.md')],
      );
    });
  });

  group('seam markers', () {
    Map<String, String> files({String a = '// PhysiqueOS seam: S6'}) => {
      'lib/core/utils/locator.dart': '// PhysiqueOS seam: S1, S6',
      'lib/a.dart': a,
      'lib/b.dart': '',
    };

    test('markers that match the table pass', () {
      expect(checkSeams(files(), _seams), isEmpty);
    });

    test('a listed active file without its marker fails', () {
      expect(checkSeams(files(a: ''), _seams), [
        contains('S6 is active but lib/a.dart has no marker'),
      ]);
    });

    test('an unknown, planned or misplaced marker fails', () {
      expect(checkSeams(files(a: '// PhysiqueOS seam: S6, S9'), _seams), [
        contains('S9, which SEAMS.md lacks'),
      ]);
      expect(
        checkSeams({
          ...files(),
          'lib/b.dart': '// PhysiqueOS seam: S2',
        }, _seams),
        [contains('S2, which is still planned')],
      );
      expect(
        checkSeams({...files(), 'lib/c.dart': '# PhysiqueOS seam: S1'}, _seams),
        [contains('lib/c.dart has a marker for seam S1 but is not listed')],
      );
    });

    test('a listed file that does not exist fails', () {
      expect(checkSeams({...files()}..remove('lib/b.dart'), _seams), [
        contains('no such file'),
      ]);
    });

    test('PhysiqueOS-owned files are not seams', () {
      expect(
        checkSeams({
          ...files(),
          'lib/physiqueos/x.dart': '// PhysiqueOS seam: S99',
        }, _seams),
        isEmpty,
      );
    });
  });

  group('S1 order', () {
    const ok = '''
  locator.registerLazySingleton<HealthService>(() => healthService);
  await registerPhysiqueOS(locator, supabaseConfigured: x);
  await ensureConfigInitialized(locator());
''';

    test('after the last registration and before startup passes', () {
      expect(checkS1Order(ok), isEmpty);
    });

    test('a registration after S1 fails', () {
      expect(checkS1Order('$ok  locator.registerFactory<A>(() => A());\n'), [
        contains('registers after S1'),
      ]);
    });

    test('S1 after ensureConfigInitialized, or missing, fails', () {
      expect(
        checkS1Order('''
  await ensureConfigInitialized(locator());
  await registerPhysiqueOS(locator, supabaseConfigured: x);
'''),
        [contains('before ensureConfigInitialized')],
      );
      expect(checkS1Order(''), [contains('exactly once')]);
    });
  });

  test('assert in the DI folder fails; mentions in comments do not', () {
    expect(
      checkNoAssert({
        'lib/physiqueos/core/di/a.dart': '/// never `assert`\n// assert(x)',
        'lib/physiqueos/other.dart': 'assert(x);',
      }),
      isEmpty,
    );
    expect(
      checkNoAssert({'lib/physiqueos/core/di/a.dart': '  assert(x != null);'}),
      [contains('uses assert')],
    );
  });

  group('Supabase references', () {
    const locator = '''
  // PhysiqueOS seam: S10 — skip Supabase unless configured.
  final supabaseConfigured = isSupabaseConfigured(url, key);
  if (supabaseConfigured) {
    await Supabase.initialize(url: url);
    locator.registerLazySingleton<SupabaseClient>(
      () => Supabase.instance.client,
    );
  }
''';

    test('the data source and the S10 block may reference Supabase', () {
      expect(
        checkSupabaseReferences({
          'lib/core/utils/locator.dart': locator,
          'lib/features/add_meal/data/data_sources/sp_food_data_source.dart':
              'locator<SupabaseClient>()',
        }),
        isEmpty,
      );
    });

    test('a reference anywhere else fails', () {
      expect(
        checkSupabaseReferences({
          'lib/core/utils/locator.dart':
              '$locator  final c = Supabase.instance.client;\n',
          'lib/physiqueos/x.dart': 'SupabaseClient? client;',
        }),
        hasLength(2),
      );
    });
  });

  group('release guard (C1)', () {
    Map<String, String> files(String workflow) => {
      '.github/workflows/default_workflow.yml': workflow,
      '.github/workflows/play-screenshots.yml':
          "jobs:\n  screenshots:\n    if: $repositoryGuard\n"
          '    environment: release-ship\n',
    };

    test('requiresTerm needs the term as a top-level conjunct', () {
      expect(requiresTerm("$repositoryGuard && a", repositoryGuard), isTrue);
      expect(requiresTerm("a && ($repositoryGuard)", repositoryGuard), isFalse);
      expect(
        requiresTerm("$repositoryGuard && a || b", repositoryGuard),
        isFalse,
      );
      expect(
        requiresTerm('a && (b || c) && $repositoryGuard', repositoryGuard),
        isTrue,
      );
    });

    test('every if: style is read', () {
      final w = files(_workflow)['.github/workflows/default_workflow.yml']!;
      for (final job in [
        'release-gate',
        'ios-build',
        'ios-integration-tests-retry',
      ]) {
        expect(
          requiresTerm(jobCondition(jobBlock(w, job)!)!, repositoryGuard),
          isTrue,
          reason: job,
        );
      }
    });

    test('a removed or weakened guard fails', () {
      final errors = checkWorkflowGuards(
        files(
          _workflow.replaceFirst(
            "github.repository == 'simonoppowa/OpenNutriTracker' &&\n",
            '',
          ),
        ),
      );
      expect(errors, contains(contains('job release-gate must require')));
      final weakened = checkWorkflowGuards(
        files(
          _workflow.replaceFirst(
            "&& !cancelled() }}",
            "&& !cancelled() || true }}",
          ),
        ),
      );
      expect(weakened, contains(contains('job ios-build must require')));
    });

    test('a release job no longer behind release-gate fails', () {
      final errors = checkWorkflowGuards(
        files(
          _workflow.replaceFirst(
            "      needs.release-gate.result == 'success'\n",
            '      true\n',
          ),
        ),
      );
      expect(errors, contains(contains('android-deploy must require')));
      expect(errors, contains(contains('android-deploy uses a release')));
    });

    test('a new job with a release environment must be guarded', () {
      final errors = checkWorkflowGuards({
        ...files(_workflow),
        '.github/workflows/new.yml':
            'jobs:\n  ship:\n    environment:\n      name: release-publish\n',
      });
      expect(errors, contains(contains('new.yml: job ship uses a release')));
    });
  });

  test(
    'DI refusals hold (asserts on here; CI repeats it with them off)',
    () async {
      expect(await checkDiReleaseMode(requireAssertsOff: false), isEmpty);
      expect(await checkDiReleaseMode(), [contains('--no-enable-asserts')]);
    },
  );

  test('only the exercise pack may be ignored, and never committed', () {
    const folder = 'assets/physiqueos/exercises';
    expect(checkIgnoredFiles(['$folder/squat-start.webp']), isEmpty);
    expect(checkIgnoredFiles(['lib/physiqueos/a.lock']), hasLength(1));
    expect(
      checkExercisePack([
        '$folder/.gitignore',
        '$folder/README.md',
        '$folder/own-overhead-press-start.webp',
      ]),
      isEmpty,
    );
    expect(
      checkExercisePack(['$folder/library.json', '$folder/squat-start.webp']),
      hasLength(2),
    );
  });

  test('the repository passes every static check', () {
    expect(runStaticChecks(RepoFiles.load(Directory.current)), isEmpty);
  });

  test('removing any guard from the real workflows is caught', () {
    final repo = RepoFiles.load(Directory.current);
    var guarded = 0;
    for (final path in guardedJobs.keys) {
      final unguarded = repo
          .read(path)
          .replaceAll('$repositoryGuard &&\n', '')
          .replaceAll('$repositoryGuard && ', '')
          .replaceAll('$repositoryGuard\n      && ', '')
          .replaceAll('    if: $repositoryGuard\n', '');
      final errors = checkWorkflowGuards({...repo.files, path: unguarded});
      for (final job in guardedJobs[path]!) {
        expect(
          errors,
          contains(contains('job $job must require')),
          reason: job,
        );
        guarded++;
      }
    }
    expect(guarded, 12);
  });
}
