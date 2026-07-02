import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:video_thumbnail/video_thumbnail.dart';

class GeminiVideoApiService {
  static const String _apiUrl =
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash:generateContent';
  static final String _apiKey = dotenv.env['GEMINI_API_KEY'] ?? '';

  /// Extract frames from video and analyze with Gemini
  static Future<String> guessMovieFromVideo(String videoPath) async {
    try {
      final frames = await _extractFramesFromVideo(videoPath);
      return await _processVideoFrames(frames);
    } catch (e) {
      return 'Error: $e';
    }
  }

  /// Extract frames from video bytes
  static Future<String> guessMovieFromVideoBytes(List<int> bytes, String fileName) async {
    try {
      // Save bytes to temporary file for frame extraction
      final tempDir = Directory.systemTemp;
      final tempFile = File('${tempDir.path}/$fileName');
      await tempFile.writeAsBytes(bytes);
      
      final frames = await _extractFramesFromVideo(tempFile.path);
      
      // Clean up temp file
      await tempFile.delete();
      
      return await _processVideoFrames(frames);
    } catch (e) {
      return 'Error: $e';
    }
  }

  /// Extract 10 frames from video at different intervals
  static Future<List<Uint8List>> _extractFramesFromVideo(String videoPath) async {
    final frames = <Uint8List>[];
    
    try {
      // Extract 10 frames at different time intervals
      for (int i = 0; i < 10; i++) {
        final timeMs = i * 1000; // Extract frame every second for first 10 seconds
        
        final thumbnail = await VideoThumbnail.thumbnailData(
          video: videoPath,
          imageFormat: ImageFormat.JPEG,
          timeMs: timeMs,
          quality: 75,
        );
        
        if (thumbnail != null) {
          frames.add(thumbnail);
        }
      }
      
    
      
    } catch (e) {
      throw Exception('Failed to extract frames: $e');
    }
    
    if (frames.isEmpty) {
      throw Exception('No frames could be extracted from video');
    }
    
    return frames;
  }

  /// Process multiple video frames with Gemini API
  static Future<String> _processVideoFrames(List<Uint8List> frames) async {
    final parts = <Map<String, dynamic>>[];
    
    // Add instruction text
    parts.add({
      "text": "You are a movies/series identifier. Analyze the given video frames and respond in the format: movie name|release year|confidence%. These are frames from the same video, use all frames to make the best identification."
    });
    
    // Add all frames as base64 images
    for (final frame in frames) {
      final base64Image = base64Encode(frame);
      parts.add({
        "inline_data": {
          "mime_type": "image/jpeg",
          "data": base64Image
        }
      });
    }

    final body = jsonEncode({
      "contents": [
        {
          "role": "user",
          "parts": parts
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
    print(response.body);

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
