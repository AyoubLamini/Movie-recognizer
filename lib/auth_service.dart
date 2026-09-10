import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'api_service.dart';

class AuthService {
  static final GoogleSignIn _googleSignIn = GoogleSignIn(
    // Backend's Web Client ID (allows backend to verify the token)
    serverClientId: '503901379411-h7iriesfocdeaf2sq7mioref5lj3scas.apps.googleusercontent.com',
  );

  static String? _jwtToken;
  static String? get token => _jwtToken;

  static Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _jwtToken = prefs.getString('jwt_token');
    } catch (e) {
      debugPrint('Error initializing AuthService: $e');
    }
  }

  static Future<String?> signIn() async {
    try {
      // Force sign out first to clear any cached, expired ID tokens
      await _googleSignIn.signOut();
      final GoogleSignInAccount? account = await _googleSignIn.signIn();
      if (account == null) return 'Sign in canceled by user.';

      final GoogleSignInAuthentication auth = await account.authentication;
      final String? idToken = auth.idToken;

      if (idToken == null) throw Exception('Failed to get ID token');

      final backendUrl = ApiService.baseUrl;
      final uri = Uri.parse('$backendUrl/api/auth/google');
      
      final response = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'idToken': idToken}),
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true && data['token'] != null) {
          _jwtToken = data['token'];
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('jwt_token', _jwtToken!);
          return null; // success
        }
      }
      throw Exception('Server rejected the login: HTTP ${response.statusCode} - ${response.body}');
    } catch (e) {
      debugPrint('Sign in error: $e');
      return e.toString();
    }
  }

  static Future<void> signOut() async {
    await _googleSignIn.signOut();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('jwt_token');
    _jwtToken = null;
  }
}
