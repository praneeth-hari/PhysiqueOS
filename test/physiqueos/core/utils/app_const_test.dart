// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/utils/app_const.dart';
import 'package:opennutritracker/core/utils/url_const.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Seam B5 (plan AD-12): the visible brand constants are PhysiqueOS's, and the
/// ones the plan leaves alone are still upstream's.
void main() {
  const source = 'https://github.com/praneeth-hari/PhysiqueOS';

  test(
    'the source link is the fork, and issues and contributing follow it',
    () {
      expect(AppConst.sourceCodeUrl, source);
      expect(AppConst.newIssueUrl, '$source/issues/new/choose');
      expect(AppConst.contributingUrl, '$source/blob/main/CONTRIBUTING.md');
    },
  );

  test('the User-Agent names PhysiqueOS and the fork, not upstream', () async {
    PackageInfo.setMockInitialValues(
      appName: 'PhysiqueOS',
      packageName: 'com.praneethhari.physiqueos',
      version: '2.7.0',
      buildNumber: '1',
      buildSignature: '',
    );
    expect(AppConst.userAgentAppName, 'PhysiqueOS');
    final agent = await AppConst.getUserAgentString();
    expect(agent, startsWith('PhysiqueOS - '));
    expect(agent, contains('Version 2.7.0'));
    expect(agent, endsWith(source));
    expect(agent, isNot(contains('OpenNutriTracker')));
  });

  test('the links the plan leaves alone are still upstream\'s', () {
    expect(
      AppConst.playStoreUrl,
      'https://play.google.com/store/apps/details?id=com.opennutritracker.ont.opennutritracker',
    );
    expect(AppConst.appStoreUrl, 'https://apps.apple.com/app/id6451490901');
    expect(
      AppConst.translateUrl,
      'https://hosted.weblate.org/engage/opennutritracker/',
    );
    expect(
      URLConst.wikiCalculationsURL,
      'https://github.com/simonoppowa/OpenNutriTracker/wiki/Calculations',
    );
  });

  test('the privacy policy is our own, and complete', () {
    const page = 'https://github.com/praneeth-hari/PhysiqueOS/blob/main/';
    expect(URLConst.privacyPolicyURLEn, startsWith(page));
    final file = File(URLConst.privacyPolicyURLEn.substring(page.length));
    expect(file.existsSync(), isTrue);
    // What is left to fill in stands in brackets.
    expect(
      file.readAsStringSync(),
      isNot(contains(RegExp(r'\[[^\]]*\](?!\()'))),
    );
  });

  test('the report-error email is gone, and nothing refers to it', () {
    final users = [
      for (final root in ['lib', 'test/physiqueos', 'test/features'])
        ...Directory(root)
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('.dart'))
            .where((f) => !f.path.endsWith('app_const_test.dart'))
            .where((f) => f.readAsStringSync().contains('reportErrorEmail'))
            .map((f) => f.path),
    ];
    expect(users, isEmpty);
    expect(
      File('lib/core/utils/app_const.dart').readAsStringSync(),
      isNot(contains('opennutritracker-dev@pm.me')),
    );
  });

  group('the issue chooser', () {
    final config = File('.github/ISSUE_TEMPLATE/config.yml').readAsStringSync();

    test('keeps blank issues off and the Open Food Facts link', () {
      expect(config, contains('blank_issues_enabled: false'));
      expect(config, contains('name: Open Food Facts'));
      expect(config, contains('url: https://world.openfoodfacts.org/'));
    });

    test('has no upstream privacy-policy or Discussions link', () {
      expect(config, isNot(contains('iubenda')));
      expect(config, isNot(contains('Privacy policy')));
      expect(config, isNot(contains('Discussions')));
      expect(config, isNot(contains('simonoppowa')));
      expect(
        RegExp(r'^\s*- name:', multiLine: true).allMatches(config),
        hasLength(1),
      );
    });
  });

  group('the bug-report template', () {
    final template = File(
      '.github/ISSUE_TEMPLATE/bug_report.yml',
    ).readAsStringSync();

    test('is branded PhysiqueOS', () {
      expect(template, contains('behaviour in PhysiqueOS'));
      expect(template, contains('I am reporting a bug in PhysiqueOS'));
      expect(template, isNot(contains('OpenNutriTracker')));
    });

    test('warns that issues are public and what to leave out', () {
      expect(template, contains('GitHub issues are public'));
      expect(template, contains('personal health information'));
      expect(template, contains('personal identifiers'));
      expect(template, contains('unredacted logs'));
      expect(
        template,
        contains('I understand this issue is public'),
        reason: 'the warning is also a required checkbox',
      );
    });
  });

  group('the question template', () {
    final template = File(
      '.github/ISSUE_TEMPLATE/question.yml',
    ).readAsStringSync();

    test('is branded PhysiqueOS', () {
      expect(template, contains('contributing to PhysiqueOS'));
      expect(template, isNot(contains('OpenNutriTracker')));
    });

    test('warns that questions are public and what to leave out', () {
      expect(template, contains('GitHub questions are public'));
      expect(template, contains('personal health information'));
      expect(template, contains('personal identifiers'));
      expect(template, contains('unredacted logs'));
    });

    test('requires a checkbox confirming the warning', () {
      final box = RegExp(
        r'- label: I understand this question is public[^\n]*\n\s+required: true',
      );
      expect(box.hasMatch(template), isTrue);
    });

    test('keeps its fields, options and existing checkboxes', () {
      expect(template, startsWith('name: Question\n'));
      expect(template, contains('title: "[Question]: "'));
      expect(template, contains('labels: ["question"]'));
      for (final id in [
        'question',
        'context',
        'topic',
        'platform',
        'checklist',
      ]) {
        expect(template, contains('id: $id\n'), reason: id);
      }
      for (final option in [
        'Using the app',
        'Food databases / search',
        'Export / import',
        'Privacy / data storage',
        'Building from source',
        'Contributing / development',
        'Translations / localization',
        'Releases / store builds',
        'Both / not platform-specific',
      ]) {
        expect(template, contains('- $option\n'), reason: option);
      }
      expect(
        template,
        contains('- label: I have checked the README and existing issues'),
      );
      expect(
        template,
        contains('- label: This is a question, not a bug report'),
      );
    });
  });

  group('the feature-request template', () {
    final template = File(
      '.github/ISSUE_TEMPLATE/feature_request.yml',
    ).readAsStringSync();

    test('is branded PhysiqueOS', () {
      expect(template, contains('improvement for PhysiqueOS'));
      expect(template, contains('make PhysiqueOS better'));
      expect(template, contains('feature idea for PhysiqueOS'));
      expect(template, isNot(contains('OpenNutriTracker')));
    });

    test('warns that feature requests are public and what to leave out', () {
      expect(template, contains('GitHub feature requests are public'));
      expect(template, contains('personal health information'));
      expect(template, contains('personal identifiers'));
      expect(template, contains('unredacted logs or screenshots'));
      expect(template, contains('do not attach unredacted screenshots'));
    });

    test('requires a checkbox confirming the warning', () {
      final box = RegExp(
        r'- label: I understand this feature request is public[^\n]*\n\s+required: true',
      );
      expect(box.hasMatch(template), isTrue);
    });

    test('keeps its fields, options and existing checkboxes', () {
      expect(template, startsWith('name: Feature request\n'));
      expect(template, contains('title: "[Feature]: "'));
      expect(template, contains('labels: ["enhancement"]'));
      for (final id in [
        'problem',
        'solution',
        'alternatives',
        'area',
        'platforms',
        'mocks',
        'additional',
        'checklist',
      ]) {
        expect(template, contains('id: $id\n'), reason: id);
      }
      for (final option in [
        'Onboarding',
        'Home / dashboard',
        'Food search / Open Food Facts',
        'Food search / backend databases',
        'Barcode scanner',
        'Meal detail / logging',
        'Custom meals',
        'Recipes',
        'Diary / calendar',
        'Micronutrients',
        'Activities',
        'Water tracker',
        'Fasting timer',
        'Weight history',
        'Profile / goals',
        'Settings / theme / units',
        'Export / import',
        'Accessibility',
        'Other',
        'Android',
        'iOS',
        'Both',
      ]) {
        expect(template, contains('- $option\n'), reason: option);
      }
      expect(template, contains('- label: I have searched existing issues'));
      expect(
        RegExp(r'multiple: true').allMatches(template),
        hasLength(2),
        reason: 'area and platforms stay multi-select',
      );
    });
  });
}
