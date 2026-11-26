/// Supabase, Backend API va ilova konfiguratsiyasi.
/// Production buildda `--dart-define-from-file=dart_defines.json` orqali uzating.
class AppConfig {
  AppConfig._();

  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://suizmyz.netlify.app',
  );

  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://lqbipdkrzvmhwyoeyxlq.supabase.co',
  );

  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_dtsNmEmWNLTXHe125cViaQ_cWidJg0h',
  );

  static bool get isSupabaseConfigured =>
      !supabaseUrl.contains('your-project') &&
      !supabaseAnonKey.contains('your-anon-key');

  // Standart Android yuklab olish yo'llari (PDF 5-sahifa)
  static const String defaultAudioFolder = '/storage/emulated/0/Music/suiz.myz/Audio';
  static const String defaultVideoFolder = '/storage/emulated/0/Movies/suiz.myz/Clips';
  static const String defaultSubtitleFolder = '/storage/emulated/0/Music/suiz.myz/Subtitles';
}
