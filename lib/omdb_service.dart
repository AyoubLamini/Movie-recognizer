import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';

class OmdbService {
  static const String _baseUrl = 'https://www.omdbapi.com/'; 
  
  static String get _apiKey {
    final key = dotenv.env['OMDB_API_KEY'];
    if (key == null || key.isEmpty) {
      throw Exception('OMDB_API_KEY not found in .env file');
    }
    return key;
  }

  static Future<MovieDetails?> getMovieDetails(String title, String releaseYear) async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl?apikey=$_apiKey&t=${Uri.encodeComponent(title)}&y=${Uri.encodeComponent(releaseYear)}&plot=short'),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['Response'] == 'True') {
          return MovieDetails.fromJson(data);
        }
      }
      return null;
    } catch (e) {
      return null;
    }
  }
}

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
  });

  factory MovieDetails.fromJson(Map<String, dynamic> json) {
    return MovieDetails(
      title: json['Title'] ?? '',
      year: json['Year'] ?? '',
      rated: json['Rated'] ?? '',
      released: json['Released'] ?? '',
      runtime: json['Runtime'] ?? '',
      genre: json['Genre'] ?? '',
      director: json['Director'] ?? '',
      writer: json['Writer'] ?? '',
      actors: json['Actors'] ?? '',
      plot: json['Plot'] ?? '',
      language: json['Language'] ?? '',
      country: json['Country'] ?? '',
      awards: json['Awards'] ?? '',
      poster: json['Poster'] ?? '',
      imdbRating: json['imdbRating'] ?? 'N/A',
      imdbID: json['imdbID'] ?? '',
      type: json['Type'] ?? 'movie',
      totalSeasons: json['totalSeasons'],
    );
  }

  String get displayType {
    if (type.toLowerCase() == 'series') {
      return totalSeasons != null ? 'TV Series • $totalSeasons seasons' : 'TV Series';
    }
    return 'Movie';
  }

  String get imdbUrl => 'https://www.imdb.com/title/$imdbID/';
  
  String get trailerSearchUrl => 'https://www.youtube.com/results?search_query=${Uri.encodeComponent(title)} trailer';
  // tt0816692/
}
