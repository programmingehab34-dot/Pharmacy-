/// إعدادات الاتصال بمشروع Supabase.
///
/// [anonKey] مفتاح عام مخصص للتطبيقات، وليس مفتاح service_role.
/// يمكن تمريره أثناء البناء عبر:
/// `--dart-define=SUPABASE_ANON_KEY=...`
class SupabaseConfig {
  const SupabaseConfig._();

  static const String url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://haytbsjzsnbjtdgnyxag.supabase.co',
  );

  static const String anonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
  );

  static bool initialized = false;

  static bool get isConfigured =>
      url.trim().isNotEmpty &&
      anonKey.trim().isNotEmpty &&
      !anonKey.contains('PASTE');
}
