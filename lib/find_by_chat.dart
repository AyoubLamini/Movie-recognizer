import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';

class DeepSeekApiService {
  // Use OpenRouter API base URL
  static const String _apiUrl = 'https://api.deepseek.com/chat/completions';
  static final String _apiKey = dotenv.env['DEEPSEEK_API_KEY'] ?? '';

  static Future<String> getMovieSuggestion(String userDescription) async {
    final uri = Uri.parse(_apiUrl);
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $_apiKey',
    };
    final body = jsonEncode({
      "model": "deepseek-chat",
      "messages": [
        {
          "role": "system",
          "content": "Find movies/series from descriptions. Respond: 'Name|Year|Confidence%' or 'not found'. No other text."
        },
        {
          "role": "user",
          "content": userDescription
        }
      ],
      "stream": false,
      "temperature": 0.7,
      "max_tokens": 15,
    });
    
    final response = await http.post(uri, headers: headers, body: body);
    // print response.body
   

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['choices'][0]['message']['content'] ?? '';
    } else {
      throw Exception('Failed to get suggestion: ${response.statusCode}\n${response.body}');
    }
  }
}
