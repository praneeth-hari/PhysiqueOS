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

  test('the privacy policy is still upstream\'s (an unresolved item)', () {
    expect(
      URLConst.privacyPolicyURLEn,
      'https://www.iubenda.com/privacy-policy/53501884',
    );
    expect(
      URLConst.privacyPolicyURLDe,
      'https://www.iubenda.com/privacy-policy/53922100',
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
}
