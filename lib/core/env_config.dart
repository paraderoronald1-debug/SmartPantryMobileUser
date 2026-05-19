import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Environment configuration for the Smart Pantry application.
///
/// This class manages all environment-specific configuration values
/// loaded from the .env file using flutter_dotenv.
class EnvConfig {
  static late String _apiBaseUrl;
  static late String _supabaseUrl;
  static late String _supabaseAnonKey;
  static late String _appEnvironment;

  /// Initialize environment configuration
  /// Call this in main() before running the app
  static Future<void> initialize() async {
    await dotenv.load();

    _apiBaseUrl = dotenv.env['API_BASE_URL'] ?? 'http://localhost:8000';

    _supabaseUrl = dotenv.env['SUPABASE_URL'] ?? '';

    _supabaseAnonKey = dotenv.env['SUPABASE_ANON_KEY'] ?? '';

    _appEnvironment = dotenv.env['APP_ENVIRONMENT'] ?? 'development';

    if (_supabaseUrl.isEmpty || _supabaseAnonKey.isEmpty) {
      throw Exception(
        'Missing required Supabase configuration in .env file.\n'
        'Please set SUPABASE_URL and SUPABASE_ANON_KEY.',
      );
    }
  }

  /// API base URL for FastAPI backend
  static String get apiBaseUrl => _apiBaseUrl;

  /// Supabase project URL
  static String get supabaseUrl => _supabaseUrl;

  /// Supabase anonymous key
  static String get supabaseAnonKey => _supabaseAnonKey;

  /// Application environment
  static String get appEnvironment => _appEnvironment;

  /// Check if running in development mode
  static bool get isDevelopment => _appEnvironment == 'development';

  /// Check if running in production mode
  static bool get isProduction => _appEnvironment == 'production';

  /// API timeout in seconds
  static int get apiTimeoutSeconds =>
      int.tryParse(dotenv.env['API_TIMEOUT_SECONDS'] ?? '30') ?? 30;

  /// Get all configuration as map
  static Map<String, String> get allConfig => {
    'API_BASE_URL': _apiBaseUrl,
    'SUPABASE_URL': _supabaseUrl,
    'SUPABASE_ANON_KEY': _supabaseAnonKey,
    'APP_ENVIRONMENT': _appEnvironment,
    'API_TIMEOUT_SECONDS': apiTimeoutSeconds.toString(),
  };
}
