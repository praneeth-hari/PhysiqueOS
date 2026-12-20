// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/utils/env.dart';
import 'package:opennutritracker/physiqueos/core/config/supabase_config.dart';

void main() {
  const realUrl = 'https://abcdefghijklmnop.supabase.co';
  const realKey = 'sb_publishable_9f8e7d6c5b4a';

  test('a real https URL with a real key is configured', () {
    expect(isSupabaseConfigured(realUrl, realKey), isTrue);
    expect(isSupabaseConfigured('https://db.example.org/', realKey), isTrue);
  });

  group('URL is not real', () {
    for (final url in [
      '',
      '   ',
      'PROJECT_URL',
      'supabase.co',
      'http://abcdefghijklmnop.supabase.co',
      'ftp://abcdefghijklmnop.supabase.co',
      'https://',
      'https://supabase.invalid',
      'https://SUPABASE.INVALID',
      'https://project.example.invalid',
      'https://stub.supabase.co',
      'https://Stub.Supabase.co/',
    ]) {
      test('"$url"', () {
        expect(isSupabaseConfigured(url, realKey), isFalse);
      });
    }
  });

  group('key is missing or a placeholder', () {
    for (final key in [
      '',
      '   ',
      'ci-stub',
      'CI-STUB',
      'stub',
      'placeholder',
      'changeme',
      'unconfigured',
      'Unconfigured',
      'none',
      'null',
      'ANON_KEY',
      'your-anon-key',
      'YOUR_ANON_KEY',
      '<key>',
    ]) {
      test('"$key"', () {
        expect(isSupabaseConfigured(realUrl, key), isFalse);
      });
    }
  });

  test('the PhysiqueOS sentinels are not configured', () {
    expect(
      isSupabaseConfigured('https://supabase.invalid', 'unconfigured'),
      isFalse,
    );
  });

  test('the .env this build was compiled with is not a real backend', () {
    // CI writes https://stub.supabase.co / ci-stub; PhysiqueOS ships the
    // sentinels above. Either way the S10 guard must skip Supabase.
    expect(
      isSupabaseConfigured(Env.supabaseProjectUrl, Env.supabaseProjectAnonKey),
      isFalse,
    );
  });
}
