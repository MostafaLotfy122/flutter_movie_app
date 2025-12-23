class Movie {
  final int id;
  final String title;
  final int year;
  final double rating;
  final String poster;
  final List<String> genres;
  final List<String> cast;
  final String? synopsis;
  final String? director;
  final int? duration;
  final List<String>? screenshots;
  final List<Map<String, String>>? castDetails;

  Movie({
    required this.id,
    required this.title,
    required this.year,
    required this.rating,
    required this.poster,
    required this.genres,
    required this.cast,
    this.synopsis,
    this.director,
    this.duration,
    this.screenshots,
    this.castDetails,
  });
Map<String, dynamic> toJson() {
  return {
    'id': id,
    'title': title,
    'year': year,
    'rating': rating,
    'poster': poster,
    'genres': genres,
    'cast': cast,
    'synopsis': synopsis ?? '',
    'director': director ?? '',
    'duration': duration ?? 120,
  };
}

  factory Movie.fromJson(Map<String, dynamic> json) {
    return Movie(
      id: json['id'] ?? 0,
      title: json['title'] ?? 'Unknown Title',
      year: json['year'] ?? 0,
      rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
      poster: json['medium_cover_image'] ?? '',
      genres: List<String>.from(json['genres'] ?? []),
      cast: _extractCast(json['cast']),
      synopsis: json['synopsis'] ?? '',
      director: json['director'] ?? '',
      duration: json['runtime'] ?? 120,
      screenshots: _extractScreenshots(json['screenshots']),
      castDetails: _extractCastDetails(json['cast_details']),
    );
  }

  static List<String> _extractCast(dynamic castData) {
    if (castData == null) return [];
    try {
      if (castData is List) {
        return castData.take(3).map((actor) {
          if (actor is Map) return actor['name']?.toString() ?? '';
          return actor.toString();
        }).where((name) => name.isNotEmpty).toList();
      }
    } catch (e) {
      print('Error extracting cast: $e');
    }
    return [];
  }

  static List<String>? _extractScreenshots(dynamic screenshotData) {
    if (screenshotData == null) return null;
    try {
      if (screenshotData is List) {
        return screenshotData
            .map((screenshot) => screenshot.toString())
            .where((url) => url.isNotEmpty)
            .toList();
      }
    } catch (e) {
      print('Error extracting screenshots: $e');
    }
    return null;
  }

  static List<Map<String, String>>? _extractCastDetails(dynamic castDetailsData) {
    if (castDetailsData == null) return null;
    try {
      if (castDetailsData is List) {
        return castDetailsData.take(4).map((actor) {
          return {
            'name': actor['name']?.toString() ?? '',
            'character': actor['character']?.toString() ?? '',
            'image': actor['image']?.toString() ?? '',
          };
        }).toList();
      }
    } catch (e) {
      print('Error extracting cast details: $e');
    }
    return null;
  }
}