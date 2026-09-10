import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http_parser/http_parser.dart';
import 'auth_service.dart';

class MovieDetails {
  final String title;
  final String year;
  final String rated;
  final String released;
  final String runtime;
  final String genre;
  final String director;
  final String writer;
  final String actors;
  final String plot;
  final String language;
  final String country;
  final String awards;
  final String poster;
  final String imdbRating;
  final String imdbID;
  final String type;
  final String? totalSeasons;
  final String displayType;
  final String imdbUrl;
  final String trailerSearchUrl;

  MovieDetails({
    required this.title,
    required this.year,
    required this.rated,
    required this.released,
    required this.runtime,
    required this.genre,
    required this.director,
    required this.writer,
    required this.actors,
    required this.plot,
    required this.language,
    required this.country,
    required this.awards,
    required this.poster,
    required this.imdbRating,
    required this.imdbID,
    required this.type,
    this.totalSeasons,
    required this.displayType,
    required this.imdbUrl,
    required this.trailerSearchUrl,
  });

  factory MovieDetails.fromJson(Map<String, dynamic> json) {
    final title = json['title'] ?? json['Title'] ?? '';
    final type = json['type'] ?? json['Type'] ?? 'movie';
    final totalSeasons = json['totalSeasons'];
    final imdbID = json['imdbID'] ?? '';

    String displayType = 'Movie';
    if (type.toString().toLowerCase() == 'series') {
      displayType = totalSeasons != null ? 'TV Series • $totalSeasons seasons' : 'TV Series';
    } else if (type.toString().toLowerCase() == 'episode') {
      displayType = 'TV Episode';
    }

    return MovieDetails(
      title: title,
      year: json['year'] ?? json['Year'] ?? '',
      rated: json['rated'] ?? json['Rated'] ?? 'N/A',
      released: json['released'] ?? json['Released'] ?? '',
      runtime: json['runtime'] ?? json['Runtime'] ?? '',
      genre: json['genre'] ?? json['Genre'] ?? '',
      director: json['director'] ?? json['Director'] ?? '',
      writer: json['writer'] ?? json['Writer'] ?? '',
      actors: json['actors'] ?? json['Actors'] ?? '',
      plot: json['plot'] ?? json['Plot'] ?? '',
      language: json['language'] ?? json['Language'] ?? '',
      country: json['country'] ?? json['Country'] ?? '',
      awards: json['awards'] ?? json['Awards'] ?? '',
      poster: json['poster'] ?? json['Poster'] ?? '',
      imdbRating: json['imdbRating'] ?? 'N/A',
      imdbID: imdbID,
      type: type,
      totalSeasons: totalSeasons,
      displayType: json['displayType'] ?? displayType,
      imdbUrl: json['imdbUrl'] ?? (imdbID.isNotEmpty ? 'https://www.imdb.com/title/$imdbID/' : 'https://www.imdb.com/find?q=${Uri.encodeComponent(title)}'),
      trailerSearchUrl: json['trailerSearchUrl'] ?? 'https://www.youtube.com/results?search_query=${Uri.encodeComponent(title)}+trailer',
    );
  }

  Map<String, dynamic> toJson() => {
        'title': title,
        'year': year,
        'rated': rated,
        'released': released,
        'runtime': runtime,
        'genre': genre,
        'director': director,
        'writer': writer,
        'actors': actors,
        'plot': plot,
        'language': language,
        'country': country,
        'awards': awards,
        'poster': poster,
        'imdbRating': imdbRating,
        'imdbID': imdbID,
        'type': type,
        'totalSeasons': totalSeasons,
        'displayType': displayType,
        'imdbUrl': imdbUrl,
        'trailerSearchUrl': trailerSearchUrl,
      };
}

class MatchInfo {
  final String movieName;
  final String releaseYear;
  final String confidence;
  final String? explanation;

  MatchInfo({
    required this.movieName,
    required this.releaseYear,
    required this.confidence,
    this.explanation,
  });

  factory MatchInfo.fromJson(Map<String, dynamic> json) {
    return MatchInfo(
      movieName: json['movieName'] ?? '',
      releaseYear: json['releaseYear'] ?? '',
      confidence: json['confidence'] ?? '85%',
      explanation: json['explanation'],
    );
  }

  Map<String, dynamic> toJson() => {
        'movieName': movieName,
        'releaseYear': releaseYear,
        'confidence': confidence,
        'explanation': explanation,
      };
}

class RecognitionResult {
  final MovieDetails movie;
  final MatchInfo match;
  final String analyzeTime;
  final String type;
  final String description;

  RecognitionResult({
    required this.movie,
    required this.match,
    required this.analyzeTime,
    required this.type,
    this.description = '',
  });

  factory RecognitionResult.fromJson(Map<String, dynamic> json) {
    return RecognitionResult(
      movie: MovieDetails.fromJson(json['movie'] ?? {}),
      match: MatchInfo.fromJson(json['match'] ?? {}),
      analyzeTime: json['analyzeTime'] ?? '0.0 s',
      type: json['type'] ?? 'unknown',
      description: json['inputDescription'] ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'movie': movie.toJson(),
        'match': match.toJson(),
        'analyzeTime': analyzeTime,
        'type': type,
        'description': description,
      };
}

class WatchlistItem {
  final String imdbID;
  final String title;
  final String year;
  final String poster;
  final String imdbRating;
  final String displayType;
  final String imdbUrl;
  final String trailerUrl;
  final bool watched;
  final int? rating;

  WatchlistItem({
    required this.imdbID,
    required this.title,
    required this.year,
    required this.poster,
    required this.imdbRating,
    required this.displayType,
    required this.imdbUrl,
    required this.trailerUrl,
    this.watched = false,
    this.rating,
  });

  factory WatchlistItem.fromMovieDetails(MovieDetails movie) {
    return WatchlistItem(
      imdbID: movie.imdbID,
      title: movie.title,
      year: movie.year,
      poster: movie.poster,
      imdbRating: movie.imdbRating,
      displayType: movie.displayType,
      imdbUrl: movie.imdbUrl,
      trailerUrl: movie.trailerSearchUrl,
    );
  }

  factory WatchlistItem.fromJson(Map<String, dynamic> json) {
    return WatchlistItem(
      imdbID: json['imdbID'] ?? '',
      title: json['title'] ?? '',
      year: json['year'] ?? '',
      poster: json['poster'] ?? '',
      imdbRating: json['imdbRating'] ?? 'N/A',
      displayType: json['displayType'] ?? 'Movie',
      imdbUrl: json['imdbUrl'] ?? '',
      trailerUrl: json['trailerUrl'] ?? '',
      watched: json['watched'] ?? false,
      rating: json['rating'],
    );
  }

  Map<String, dynamic> toJson() => {
        'imdbID': imdbID,
        'title': title,
        'year': year,
        'poster': poster,
        'imdbRating': imdbRating,
        'displayType': displayType,
        'imdbUrl': imdbUrl,
        'trailerUrl': trailerUrl,
        'watched': watched,
        'rating': rating,
      };

  WatchlistItem copyWith({bool? watched, int? rating, bool clearRating = false}) {
    return WatchlistItem(
      imdbID: imdbID,
      title: title,
      year: year,
      poster: poster,
      imdbRating: imdbRating,
      displayType: displayType,
      imdbUrl: imdbUrl,
      trailerUrl: trailerUrl,
      watched: watched ?? this.watched,
      rating: clearRating ? null : (rating ?? this.rating),
    );
  }
}

class ApiService {
  static String? _customBaseUrl;

  static String get baseUrl {
    if (_customBaseUrl != null && _customBaseUrl!.trim().isNotEmpty) {
      final custom = _customBaseUrl!.trim();
      return custom.endsWith('/') ? custom.substring(0, custom.length - 1) : custom;
    }
    final url = dotenv.env['BACKEND_URL'] ?? 'http://10.0.2.2:3005';
    return url.endsWith('/') ? url.substring(0, url.length - 1) : url;
  }

  static set customBaseUrl(String? url) {
    _customBaseUrl = url?.trim();
  }

  static Map<String, String> get _headers {
    final token = AuthService.token;
    return token != null ? {'Authorization': 'Bearer $token'} : {};
  }

  /// Test connection to backend health endpoint
  static Future<Map<String, dynamic>> testHealth() async {
    final uri = Uri.parse('$baseUrl/api/health');
    debugPrint('[ApiService] Testing health check at $uri...');
    final start = DateTime.now();
    try {
      final response = await http.get(uri, headers: _headers).timeout(const Duration(seconds: 8));
      final latency = DateTime.now().difference(start).inMilliseconds;
      debugPrint('[ApiService] Health check response: ${response.statusCode} - ${response.body}');
      if (response.statusCode == 200) {
        return {
          'ok': true,
          'latency': latency,
          'message': 'Connected! (HTTP 200, ${latency}ms)',
          'body': response.body,
        };
      } else {
        return {
          'ok': false,
          'latency': latency,
          'message': 'HTTP ${response.statusCode}: ${response.body}',
        };
      }
    } catch (e) {
      final latency = DateTime.now().difference(start).inMilliseconds;
      debugPrint('[ApiService] Health check failed: $e');
      return {
        'ok': false,
        'latency': latency,
        'message': '$e',
      };
    }
  }

  /// Fetch current user profile and credits
  static Future<Map<String, dynamic>> fetchMe() async {
    final uri = Uri.parse('$baseUrl/api/auth/me');
    debugPrint('[ApiService] Fetching user profile from $uri...');
    try {
      final response = await http.get(uri, headers: _headers).timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          return data['user'];
        }
      }
      if (response.statusCode == 401) {
        throw Exception('Unauthorized');
      }
      throw Exception('Failed to fetch profile: ${response.statusCode}');
    } catch (e) {
      debugPrint('[ApiService] fetchMe error: $e');
      rethrow;
    }
  }

  /// Fetch the current user's watchlist
  static Future<List<WatchlistItem>> fetchWatchlist() async {
    final uri = Uri.parse('$baseUrl/api/watchlist');
    try {
      final response = await http.get(uri, headers: _headers).timeout(const Duration(seconds: 10));
      if (response.statusCode == 401) {
        throw Exception('Unauthorized');
      }
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          final items = (data['items'] as List).cast<Map<String, dynamic>>();
          return items.map((e) => WatchlistItem.fromJson(e)).toList();
        }
      }
      throw Exception('Failed to fetch watchlist: ${response.statusCode}');
    } catch (e) {
      debugPrint('[ApiService] fetchWatchlist error: $e');
      rethrow;
    }
  }

  /// Add a movie/series to the watchlist
  static Future<void> addToWatchlist(MovieDetails movie) async {
    final uri = Uri.parse('$baseUrl/api/watchlist');
    final item = WatchlistItem.fromMovieDetails(movie);
    try {
      final response = await http.post(
        uri,
        headers: {'Content-Type': 'application/json', ..._headers},
        body: jsonEncode(item.toJson()),
      ).timeout(const Duration(seconds: 10));
      if (response.statusCode == 401) {
        throw Exception('Unauthorized');
      }
      if (response.statusCode != 200) {
        throw Exception('Failed to add to watchlist: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('[ApiService] addToWatchlist error: $e');
      rethrow;
    }
  }

  /// Update the watched status and/or personal rating (1-10) for a watchlist item.
  static Future<void> updateWatchlistItem(String imdbID, {bool? watched, int? rating, bool clearRating = false}) async {
    final uri = Uri.parse('$baseUrl/api/watchlist/$imdbID');
    final body = <String, dynamic>{
      if (watched != null) 'watched': watched,
      if (clearRating) 'rating': null else if (rating != null) 'rating': rating,
    };
    try {
      final response = await http.patch(
        uri,
        headers: {'Content-Type': 'application/json', ..._headers},
        body: jsonEncode(body),
      ).timeout(const Duration(seconds: 10));
      if (response.statusCode == 401) {
        throw Exception('Unauthorized');
      }
      if (response.statusCode != 200) {
        throw Exception('Failed to update watchlist item: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('[ApiService] updateWatchlistItem error: $e');
      rethrow;
    }
  }

  /// Remove a movie/series from the watchlist
  static Future<void> removeFromWatchlist(String imdbID) async {
    final uri = Uri.parse('$baseUrl/api/watchlist/$imdbID');
    try {
      final response = await http.delete(uri, headers: _headers).timeout(const Duration(seconds: 10));
      if (response.statusCode == 401) {
        throw Exception('Unauthorized');
      }
      if (response.statusCode != 200) {
        throw Exception('Failed to remove from watchlist: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('[ApiService] removeFromWatchlist error: $e');
      rethrow;
    }
  }

  /// Recognize movie from an image
  static Future<RecognitionResult> recognizeImage({
    String? filePath,
    List<int>? bytes,
    required String filename,
  }) async {
    final uri = Uri.parse('$baseUrl/api/recognize/image');
    debugPrint('[ApiService] Sending image ($filename) to $uri...');
    final request = http.MultipartRequest('POST', uri);
    request.headers.addAll(_headers);

    if (filePath != null && filePath.isNotEmpty && await File(filePath).exists()) {
      request.files.add(await http.MultipartFile.fromPath(
        'image',
        filePath,
        filename: filename,
        contentType: _getImageMediaType(filename),
      ));
    } else if (bytes != null && bytes.isNotEmpty) {
      request.files.add(http.MultipartFile.fromBytes(
        'image',
        bytes,
        filename: filename,
        contentType: _getImageMediaType(filename),
      ));
    } else {
      throw Exception('No valid image data provided. Please select an image again.');
    }

    return await _sendMultipartRequest(request);
  }

  /// Recognize movie from a video clip
  static Future<RecognitionResult> recognizeVideo({
    String? filePath,
    List<int>? bytes,
    required String filename,
  }) async {
    final uri = Uri.parse('$baseUrl/api/recognize/video');
    debugPrint('[ApiService] Sending video ($filename) to $uri...');
    final request = http.MultipartRequest('POST', uri);
    request.headers.addAll(_headers);

    if (filePath != null && filePath.isNotEmpty && await File(filePath).exists()) {
      request.files.add(await http.MultipartFile.fromPath(
        'video',
        filePath,
        filename: filename,
        contentType: _getVideoMediaType(filename),
      ));
    } else if (bytes != null && bytes.isNotEmpty) {
      request.files.add(http.MultipartFile.fromBytes(
        'video',
        bytes,
        filename: filename,
        contentType: _getVideoMediaType(filename),
      ));
    } else {
      throw Exception('No valid video data provided. Please select a video again.');
    }

    return await _sendMultipartRequest(request);
  }

  /// Recognize movie from a text description
  static Future<RecognitionResult> recognizeText(String description) async {
    final uri = Uri.parse('$baseUrl/api/recognize/text');
    debugPrint('[ApiService] Sending text request to $uri...');
    try {
      final response = await http.post(
        uri,
        headers: {'Content-Type': 'application/json', ..._headers},
        body: jsonEncode({'description': description.trim()}),
      ).timeout(const Duration(seconds: 45));

      return _handleJsonResponse(response);
    } on SocketException catch (e) {
      debugPrint('[ApiService] Socket error: $e');
      throw Exception('Cannot reach server at $baseUrl.\n\nPlease check:\n1. Server is running (npm run dev)\n2. Phone and PC are on the same Wi-Fi\n3. URL is $baseUrl');
    } on TimeoutException {
      throw Exception('Connection to server timed out (45s). Please check server terminal.');
    } catch (e) {
      debugPrint('[ApiService] Text request error: $e');
      if (e.toString().contains('Failed host lookup') || e.toString().contains('Connection refused')) {
        throw Exception('Connection failed to $baseUrl.\nVerify your phone is on the same Wi-Fi.');
      }
      rethrow;
    }
  }

  static Future<RecognitionResult> _sendMultipartRequest(http.MultipartRequest request) async {
    try {
      final streamedResponse = await request.send().timeout(const Duration(seconds: 60));
      final response = await http.Response.fromStream(streamedResponse);
      return _handleJsonResponse(response);
    } on SocketException catch (e) {
      debugPrint('[ApiService] Multipart socket error: $e');
      throw Exception('Cannot reach server at $baseUrl.\n\nPlease check:\n1. Server is running (npm run dev)\n2. Phone and PC are on the same Wi-Fi\n3. URL is $baseUrl');
    } on TimeoutException {
      throw Exception('Upload timed out (60s). Please check your Wi-Fi or try a smaller file.');
    } catch (e) {
      debugPrint('[ApiService] Multipart error: $e');
      if (e.toString().contains('Failed host lookup') || e.toString().contains('Connection refused')) {
        throw Exception('Connection failed to $baseUrl.\nVerify your phone is on the same Wi-Fi.');
      }
      rethrow;
    }
  }

  static RecognitionResult _handleJsonResponse(http.Response response) {
    debugPrint('[ApiService] Response ${response.statusCode}: ${response.body}');
    try {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (data['success'] == true && data['data'] != null) {
        return RecognitionResult.fromJson(data['data']);
      } else {
        final errorMsg = data['error'] ?? 'Server error occurred with status ${response.statusCode}';
        throw Exception(errorMsg);
      }
    } catch (e) {
      if (e is FormatException) {
        throw Exception('Invalid server response: ${response.statusCode}\n${response.body}');
      }
      rethrow;
    }
  }

  static MediaType _getImageMediaType(String filename) {
    final ext = filename.split('.').last.toLowerCase();
    if (ext == 'png') return MediaType('image', 'png');
    if (ext == 'webp') return MediaType('image', 'webp');
    if (ext == 'gif') return MediaType('image', 'gif');
    return MediaType('image', 'jpeg');
  }

  static MediaType _getVideoMediaType(String filename) {
    final ext = filename.split('.').last.toLowerCase();
    if (ext == 'mov') return MediaType('video', 'quicktime');
    if (ext == 'webm') return MediaType('video', 'webm');
    if (ext == 'mkv') return MediaType('video', 'x-matroska');
    return MediaType('video', 'mp4');
  }
}
