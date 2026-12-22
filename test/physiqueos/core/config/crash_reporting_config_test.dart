// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/utils/sentry_config.dart';
import 'package:opennutritracker/physiqueos/core/config/crash_reporting_config.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

void main() {
  const real = 'https://abc123@o1.ingest.sentry.io/42';

  test('only an address Sentry can use counts', () {
    expect(isCrashReportingConfigured(real), isTrue);
    for (final dsn in [
      'DNS_URL', // .env.example
      '',
      'unconfigured',
      'https://o1.ingest.sentry.io/42',
      'https://abc123@o1.ingest.sentry.io',
      'https://abc123@o1.ingest.sentry.io/',
      'https://key@sentry.invalid/1',
      'http://abc123@o1.ingest.sentry.io/42',
    ]) {
      expect(isCrashReportingConfigured(dsn), isFalse, reason: dsn);
    }
  });

  test(
    'without the check, a placeholder keeps the app from starting',
    () async {
      addTearDown(Sentry.close);
      var started = false;
      await expectLater(
        Sentry.init(
          (options) => configureSentryOptions(options, dsn: 'DNS_URL'),
          appRunner: () => started = true,
        ),
        throwsFormatException,
      );
      expect(started, isFalse);
    },
  );

  test('main.dart asks before it starts Sentry (seam S11)', () {
    expect(
      File('lib/main.dart').readAsStringSync(),
      matches(
        RegExp(
          r'if \(kReleaseMode &&\s+hasAcceptedAnonymousData &&\s+'
          r'isCrashReportingConfigured\(Env\.sentryDns\)\)',
        ),
      ),
    );
  });
}
