/// Supabase connection settings (public values only).
/// NEVER paste the "secret" or "service_role" key here.
class SupabaseConfig {
  SupabaseConfig._();

  static const String url = 'https://llthcrwygkbqrtmebszj.supabase.co';
  static const String publishableKey =
      'sb_publishable_yz1dXUnW64E-4_3hhQ4TPg_uFWJj6FP';

  static bool get isConfigured =>
      url.startsWith('https://') && !publishableKey.startsWith('PASTE_');
}
