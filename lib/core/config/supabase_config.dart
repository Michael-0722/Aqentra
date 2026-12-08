class SupabaseConfig {
  SupabaseConfig._();

  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://wravhzwkkxpdxrrxpett.supabase.co',
  );

  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6IndyYXZoendra3hwZHhycnhwZXR0Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTQ2NjI4MjksImV4cCI6MjExMDIzODgyOX0.5n-jEDT8jLaSEdtOpubFoCxlmSBOdxib6d02FKDOAq4',
  );

  /// Returns true if Supabase URL and key are configured with non-empty, non-dummy values.
  static bool get isConfigured {
    if (supabaseUrl.trim().isEmpty || supabaseAnonKey.trim().isEmpty) {
      return false;
    }
    final uri = Uri.tryParse(supabaseUrl.trim());
    if (uri == null || !uri.hasScheme || !uri.host.contains('supabase')) {
      return false;
    }
    return true;
  }
}
   