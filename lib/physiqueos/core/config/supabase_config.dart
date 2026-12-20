// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

/// Whether a real Supabase backend is configured. Used by seam S10 in
/// `lib/core/utils/locator.dart` and by `registerPhysiqueOS`.
///
/// True only when **both** values are real:
/// - [url] is an absolute `https` URL with a host that is not reserved
///   (`*.invalid`, RFC 2606) and is not the CI stub `stub.supabase.co`, a name
///   a real Supabase project could claim;
/// - [anonKey] is non-empty and not a placeholder.
///
/// PhysiqueOS ships with `SUPABASE_PROJECT_URL="https://supabase.invalid"` and
/// `SUPABASE_PROJECT_ANON_KEY="unconfigured"`, so Supabase is skipped and the
/// offline catalog serves reference-food search. Setting a real URL and key
/// restores upstream's backend path for self-hosting.
bool isSupabaseConfigured(String url, String anonKey) =>
    _isRealUrl(url) && _isRealKey(anonKey);

bool _isRealUrl(String url) {
  final uri = Uri.tryParse(url.trim());
  if (uri == null || !uri.isAbsolute || uri.scheme != 'https') return false;
  final host = uri.host.toLowerCase();
  if (host.isEmpty) return false;
  if (host == 'invalid' || host.endsWith('.invalid')) return false;
  if (host == 'stub.supabase.co') return false;
  return true;
}

const _placeholderKeys = {
  'ci-stub',
  'stub',
  'placeholder',
  'changeme',
  'unconfigured',
  'none',
  'null',
  'anon_key',
};

bool _isRealKey(String anonKey) {
  final key = anonKey.trim().toLowerCase();
  if (key.isEmpty) return false;
  if (_placeholderKeys.contains(key)) return false;
  if (key.startsWith('your-') ||
      key.startsWith('your_') ||
      key.startsWith('<')) {
    return false;
  }
  return true;
}
