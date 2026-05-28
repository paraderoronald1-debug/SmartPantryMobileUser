import 'package:dio/dio.dart';

import '../core/env_config.dart';

class GroqAiService {
  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: 'https://api.groq.com/openai/v1',
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 60),
      sendTimeout: const Duration(seconds: 60),
      headers: {
        'Authorization': 'Bearer ${EnvConfig.groqApiKey}',
        'Content-Type': 'application/json',
      },
    ),
  );

  Future<String> generateInsights({
    required String prompt,
  }) async {
    try {
      final response = await _dio.post(
        '/chat/completions',
        data: {
          'model': 'llama-3.3-70b-versatile',
          'messages': [
            {
              'role': 'system',
              'content': '''
You are a Smart Pantry AI assistant.

Always respond ONLY with valid JSON.

Keep every response:
- short
- concise
- mobile-friendly
- maximum 1-2 sentences per insight
- under 600 total characters

Do not include markdown.
Do not include explanations outside JSON.
''',
            },
            {
              'role': 'user',
              'content': prompt,
            }
          ],
          'temperature': 0.5,
          'max_tokens': 300,
        },
      ).timeout(
        const Duration(seconds: 60),
        onTimeout: () {
          throw TimeoutException(
            'Groq API request timeout after 60 seconds',
          );
        },
      );

      final choices = response.data['choices'];

      if (choices == null || choices.isEmpty) {
        throw Exception(
          'No AI response received from Groq API.',
        );
      }

      final content = choices[0]['message']['content'];

      if (content == null || content.toString().trim().isEmpty) {
        throw Exception(
          'Groq API returned empty response.',
        );
      }

      final cleaned = content.toString().trim();

      return cleaned.length > 1500 ? cleaned.substring(0, 1500) : cleaned;
    } on TimeoutException catch (error) {
      throw Exception(
        'Groq API timeout: ${error.message}. Please try again.',
      );
    } on DioException catch (error) {
      final status = error.response?.statusCode;

      final errorMsg =
          error.response?.data?['error']?['message'] ?? 'Unknown error';

      if (status == 401 || status == 403) {
        throw Exception(
          'Groq API authentication failed. Check your API key configuration.',
        );
      } else if (status == 429) {
        throw Exception(
          'Groq API rate limit exceeded. Please try again in a few moments.',
        );
      } else if (status == 500 || status == 502 || status == 503) {
        throw Exception(
          'Groq API service temporarily unavailable. Please try again later.',
        );
      } else if (error.type == DioExceptionType.connectionTimeout) {
        throw Exception(
          'Failed to connect to Groq API. Please check your internet connection.',
        );
      } else if (error.type == DioExceptionType.receiveTimeout) {
        throw Exception(
          'Groq API response timeout. Please try again.',
        );
      } else {
        throw Exception(
          'Groq API error ($status): $errorMsg',
        );
      }
    } catch (error) {
      throw Exception(
        'Unexpected error generating AI insights: $error',
      );
    }
  }
}

class TimeoutException implements Exception {
  TimeoutException(this.message);

  final String message;

  @override
  String toString() => message;
}
