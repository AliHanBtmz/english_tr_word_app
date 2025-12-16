// filepath: lib/src/services/gemini_service.dart
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'settings_service.dart';

class GeminiService {
  GeminiService._() {
    _dio = Dio();
  }

  static final GeminiService instance = GeminiService._();
  late final Dio _dio;

  Future<Map<String, dynamic>> translateWord(String word,
      {String? model}) async {
    String? apiKey = await SettingsService.instance.getActiveApiKey();
    if (apiKey == null || apiKey.isEmpty) {
      apiKey = await SettingsService.instance.getApiKey();
    }
    if (apiKey == null || apiKey.isEmpty) throw Exception('API key not set');

    // Use provided model or fallback to a default if somehow null (though caller should provide it)
    final String modelId = model ?? 'gemini-2.5-flash';

    debugPrint('GeminiService: translateWord using model="$modelId"');

    final prompt = _getPrompt(word);

    final url = 'https://generativelanguage.googleapis.com/v1/models/$modelId:generateContent?key=$apiKey';

    final body = {
      'contents': [
        {
          'parts': [
            {'text': prompt}
          ]
        }
      ],
      'generationConfig': {
        'temperature': 0.2,
        'maxOutputTokens': 2500,
      }
    };

    try {
      final response = await _dio.post(
        url,
        data: body,
        options: Options(headers: {'Content-Type': 'application/json'}),
      );

      if (response.statusCode == 200) {
        final responseData = response.data;
        String content = '';

        try {
          content = responseData['candidates'][0]['content']['parts'][0]['text'];
        } catch (e) {
          throw Exception('Invalid response structure');
        }

        try {
          String jsonString = content.trim();
          // Clean markdown code blocks if present
          if (jsonString.startsWith('```json')) {
            jsonString = jsonString.replaceAll('```json', '').replaceAll('```', '').trim();
          } else if (jsonString.startsWith('```')) {
            jsonString = jsonString.replaceAll('```', '').trim();
          }

          final Map<String, dynamic> parsedJson = json.decode(jsonString);

          final String translation = parsedJson['translation']?.toString() ?? '';
          final Map<String, dynamic> examples = {};

          if (parsedJson['examples'] is Map) {
            final exMap = parsedJson['examples'] as Map;
            for (final level in ['A1', 'A2', 'B1', 'B2', 'C1', 'C2']) {
              if (exMap[level] != null) {
                examples[level] = exMap[level];
              }
            }
          }
          return {'translation': translation, 'examples': examples, 'raw': content};
        } catch (e) {
          debugPrint('JSON Parse Error Content: $content');
          throw Exception('JSON Parse Error. Model produced invalid JSON.');
        }
      } else {
        debugPrint('API Error Body: ${response.data}');
        throw Exception('API Error: ${response.statusCode}');
      }
    } on DioException catch (e) {
      debugPrint('GeminiService DioError: ${e.response?.data}');
      throw Exception('Connection Error: ${e.message}');
    }
  }

  Future<String> chatWithWord(String word, List<Map<String, String>> history, String newMessage, {String? model}) async {
    String? apiKey = await SettingsService.instance.getActiveApiKey();
    if (apiKey == null || apiKey.isEmpty) {
      apiKey = await SettingsService.instance.getApiKey();
    }
    if (apiKey == null || apiKey.isEmpty) throw Exception('API key not set');

    final String modelId = model ?? await SettingsService.instance.getModel();
    final url = 'https://generativelanguage.googleapis.com/v1/models/$modelId:generateContent?key=$apiKey';

    final contents = <Map<String, dynamic>>[];

    // System instruction via first message
    contents.add({
      'role': 'user',
      'parts': [{'text': 'You are an English tutor. We are discussing the word "$word". Keep replies concise and helpful. Help me practice this word.'}]
    });
    contents.add({
      'role': 'model',
      'parts': [{'text': 'Understood. I will help you practice the word "$word".'}]
    });

    for (final msg in history) {
      contents.add({
        'role': msg['role'] == 'user' ? 'user' : 'model',
        'parts': [{'text': msg['content']}]
      });
    }

    contents.add({
      'role': 'user',
      'parts': [{'text': newMessage}]
    });

    final body = {
      'contents': contents,
      'generationConfig': {
        'temperature': 0.7,
        'maxOutputTokens': 500,
      }
    };

    try {
      final response = await _dio.post(
        url,
        data: body,
        options: Options(headers: {'Content-Type': 'application/json'}),
      );

      if (response.statusCode == 200) {
        try {
          final content = response.data['candidates'][0]['content']['parts'][0]['text'];
          return content;
        } catch (e) {
          throw Exception('Invalid response structure');
        }
      } else {
        throw Exception('API Error: ${response.statusCode}');
      }
    } on DioException catch (e) {
      throw Exception('Connection Error: ${e.message}');
    }
  }

  String _getPrompt(String word) {
    return '''
You are an assistant specialized in teaching English.
For the English word "$word", provide a short Turkish translation and ONE example sentence for EACH of the 6 CEFR levels (A1, A2, B1, B2, C1, C2).
For each example, provide the English sentence and its Turkish translation.

Output ONLY a valid JSON object following this exact schema, with no extra text, explanations, or markdown fences:
{
  "translation": "<short Turkish translation of the word>",
  "examples": {
    "A1": {"en": "<English sentence>", "tr": "<Turkish translation>"},
    "A2": {"en": "<English sentence>", "tr": "<Turkish translation>"},
    "B1": {"en": "<English sentence>", "tr": "<Turkish translation>"},
    "B2": {"en": "<English sentence>", "tr": "<Turkish translation>"},
    "C1": {"en": "<English sentence>", "tr": "<Turkish translation>"},
    "C2": {"en": "<English sentence>", "tr": "<Turkish translation>"}
  }
}
''';
  }
}