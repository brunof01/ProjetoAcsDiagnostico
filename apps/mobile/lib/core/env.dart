// Lê as chaves do Supabase passadas com --dart-define-from-file=env.json.

abstract final class Env {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabasePublishableKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

  static bool get supabaseUrlPreenchida => _preenchido(supabaseUrl);
  static bool get supabasePublishableKeyPreenchida => _preenchido(supabasePublishableKey);

  static bool _preenchido(String valor) =>
      valor.isNotEmpty && !valor.contains('SEU_ID') && !valor.endsWith('...');
}
