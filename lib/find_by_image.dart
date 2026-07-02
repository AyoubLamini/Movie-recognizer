import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';

class GeminiApiService {
  static const String _apiUrl =
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash:generateContent';
  static final String _apiKey = dotenv.env['GEMINI_API_KEY'] ?? '';

  /// Guess movie from an image (local path)
  static Future<String> guessMovieFromImage(String imagePath) async {
    try {
      final bytes = await File(imagePath).readAsBytes();
      return await _processImageBytes(bytes);
    } catch (e) {
      return 'Error: $e';
    }
  }

  /// Guess movie from image bytes
  static Future<String> guessMovieFromBytes(List<int> bytes) async {
    try {
      return await _processImageBytes(bytes);
    } catch (e) {
      return 'Error: $e';
    }
  }

  static Future<String> _processImageBytes(List<int> bytes) async {
    final base64Image = base64Encode(bytes);

    final body = jsonEncode({
      "contents": [
      {
        "role": "user",
        "parts": [
          {
            "text":
            "You are a movies/series identifier. Analyze the given image and respond in the format: movie name|release year|confidence%."
          },
          {
            "inline_data": {
            "mime_type": "image/jpeg",
            "data": base64Image
            }
          }
        ]
      }
    ]
});

    final response = await http.post(
      Uri.parse(_apiUrl),
      headers: {
        "x-goog-api-key": _apiKey,
        "Content-Type": "application/json",
      },
      body: body,
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final text = data['candidates']?[0]?['content']?['parts']?[0]?['text'];
      return text ?? 'No response text.';
    } else {
      throw Exception(
          'Failed: ${response.statusCode}\n${response.body}');
    }
  }
}
