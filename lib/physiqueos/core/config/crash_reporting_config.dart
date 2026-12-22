// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

/// Whether [dsn] is an address Sentry can start with. Used by seam S11 in
/// `lib/main.dart`.
///
/// Sentry throws on anything else, before it runs the app: with the
/// placeholder from `.env.example`, a release build would never get past the
/// splash screen for a user who agreed to crash reports. PhysiqueOS has no
/// crash-reporting account yet, so such a build must start without Sentry.
bool isCrashReportingConfigured(String dsn) {
  final uri = Uri.tryParse(dsn.trim());
  return uri != null &&
      uri.isScheme('https') &&
      uri.host.isNotEmpty &&
      !uri.host.endsWith('.invalid') &&
      uri.userInfo.isNotEmpty &&
      uri.pathSegments.any((segment) => segment.isNotEmpty);
}
