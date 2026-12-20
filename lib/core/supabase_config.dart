/// Konfigurasi publik Supabase. Publishable key aman di client selama RLS aktif.
class SupabaseConfig {
  static const url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://iojesjrhhffgyexmtdta.supabase.co',
  );
  static const publishableKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_sB5cTRIwleUxGRa2n7tB-w_DJ8kAE6k',
  );
}
