import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Environment configuration for the Smart Pantry application.
///
/// This class manages all environment-specific configuration values
/// loaded from the .env file using flutter_dotenv.
class EnvConfig {
  static const _officialGroqApiBaseUrl = 'https://api.groq.com/openai/v1';

  static late String _apiBaseUrl;
  static late String _supabaseUrl;
  static late String _supabaseAnonKey;
  static late String _groqApiBaseUrl;
  static late String _groqApiKey;
  static late String _groqModel;
  static late String _storageBucket;
  static late String _appEnvironment;

  /// Initialize environment configuration
  /// Call this in main() before running the app
  static Future<void> initialize() async {
    await dotenv.load(fileName: '.env');

    _apiBaseUrl = dotenv.env['API_BASE_URL'] ?? 'http://localhost:8000';

    _supabaseUrl = dotenv.env['SUPABASE_URL'] ?? '';

    _supabaseAnonKey = dotenv.env['SUPABASE_ANON_KEY'] ?? '';

    _groqApiBaseUrl = _resolveGroqApiBaseUrl(dotenv.env['GROQ_API_BASE_URL']);
    _groqApiKey = dotenv.env['GROQ_API_KEY'] ?? '';
    _groqModel = dotenv.env['GROQ_MODEL'] ?? 'llama-3.3-70b-versatile';
    _storageBucket = dotenv.env['SUPABASE_STORAGE_BUCKET'] ?? 'pantry-images';

    _appEnvironment = dotenv.env['APP_ENVIRONMENT'] ?? 'development';

    if (_supabaseUrl.isEmpty || _supabaseAnonKey.isEmpty) {
      throw Exception(
        'Missing required Supabase configuration in .env file.\n'
        'Please set SUPABASE_URL and SUPABASE_ANON_KEY.',
      );
    }

    if (_groqModel.trim().isEmpty) {
      _groqModel = 'llama-3.3-70b-versatile';
    }
  }

  static String _resolveGroqApiBaseUrl(String? configuredValue) {
    final value = configuredValue?.trim();
    if (value == null || value.isEmpty) {
      return _officialGroqApiBaseUrl;
    }

    final normalized = value.replaceAll(RegExp(r'/+$'), '');
    if (normalized == 'https://api.groq.com/openai/v1/chat/completions') {
      return _officialGroqApiBaseUrl;
    }

    return _officialGroqApiBaseUrl;
  }

  /// API base URL for FastAPI backend
  static String get apiBaseUrl => _apiBaseUrl;

  /// Supabase project URL
  static String get supabaseUrl => _supabaseUrl;

  /// Supabase anonymous key
  static String get supabaseAnonKey => _supabaseAnonKey;

  /// Groq API base URL
  static String get groqApiBaseUrl => _groqApiBaseUrl;

  /// Groq API key
  static String get groqApiKey => _groqApiKey;

  /// Groq model identifier
  static String get groqModel => _groqModel;

  /// Storage bucket name for pantry item images
  static String get storageBucket => _storageBucket;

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
