import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';

class GeminiWholeVideoApiService {
  static const String _apiUrl =
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent';
  static final String _apiKey = dotenv.env['GEMINI_API_KEY'] ?? '';

  /// Analyze whole video with Gemini
  static Future<String> guessMovieFromWholeVideo(String videoPath) async {
    try {
      final file = File(videoPath);
      final bytes = await file.readAsBytes();
      return await _processWholeVideo(bytes);
    } catch (e) {
      return 'Error: $e';
    }
  }

  /// Analyze whole video from bytes
  static Future<String> guessMovieFromWholeVideoBytes(List<int> bytes) async {
    try {
      return await _processWholeVideo(Uint8List.fromList(bytes));
    } catch (e) {
      return 'Error: $e';
    }
  }

  /// Process whole video with Gemini API
  static Future<String> _processWholeVideo(Uint8List videoBytes) async {
    // Convert video to base64
    final base64Video = base64Encode(videoBytes);
    
    final body = jsonEncode({
      "contents": [
        {
          "role": "user",
          "parts": [
            {
              "text": "You are a movies/series identifier. Analyze the given video and respond in the format: movie name|release year|confidence%. Please identify what movie or TV series this video is from."
            },
            {
              "inline_data": {
                "mime_type": "video/mp4",
                "data": base64Video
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
    
    print('Response status: ${response.statusCode}');
    print('Response body: ${response.body}');

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final text = data['candidates']?[0]?['content']?['parts']?[0]?['text'];
      return text ?? 'No response text.';
    } else {
      throw Exception(
          'Failed: ${response.statusCode}\n${response.body}');
    }
  }

  /// Get video duration and size info for validation
  static Future<Map<String, dynamic>> getVideoInfo(String videoPath) async {
    try {
      final file = File(videoPath);
      final stat = await file.stat();
      
      return {
        'size': stat.size,
        'sizeInMB': (stat.size / (1024 * 1024)).toStringAsFixed(2),
        'exists': await file.exists(),
      };
    } catch (e) {
      return {
        'error': e.toString(),
        'exists': false,
      };
    }
  }
  
  /// Check if video size is within acceptable limits for API
  static bool isVideoSizeAcceptable(int sizeInBytes, {int maxSizeInMB = 10}) {
    final maxSizeInBytes = maxSizeInMB * 1024 * 1024;
    return sizeInBytes <= maxSizeInBytes;
  }
}
