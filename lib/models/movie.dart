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
  final String? youtubeKey;

  Movie({
    required this.id, // Must be provided when creating Movie
    required this.title,
    required this.year,
    required this.rating,
    required this.poster,
    required this.genres,
    required this.cast,
    this.synopsis, // summary optional
    this.director,
    this.duration,
    this.screenshots,
    this.castDetails,
    this.youtubeKey,
  });

// Convert Movie object to JSON
//is used to save Movie objects to (watch list, history)
  Map<String, dynamic> toJson() {
    return {
      'id': id, // Save movie ID
      'title': title,
      'year': year,
      'rating': rating,
      'poster': poster, 
      'genres': genres,
      'cast': cast,
      'synopsis': synopsis ?? '',
      'director': director ?? '', // Save director or empty string if null
      'duration': duration ?? 120, // Save duration or default 120 minutes
      'youtubeKey': youtubeKey ?? '',
    };
  }

 // Create Movie object from JSON
 //is used to create Movie objects from API (YTS API)
  factory Movie.fromJson(Map<String, dynamic> json) {
    return Movie(
      id: json['id'] ?? 0,
      title: json['title'] ?? 'Unknown Title', // Read title or default value (Unknown Title)
      year: json['year'] ?? 0,
      rating: (json['rating'] as num?)?.toDouble() ?? 0.0,// Convert rating to double safely
      poster: json['poster'] ?? json['medium_cover_image'] ?? '',  // Use 'poster' field, if not found try 'medium_cover_image'
      genres: List<String>.from(json['genres'] ?? []), // Convert genres to List<String>
      cast: json['cast'] is List ? List<String>.from(json['cast']) : [], // Convert cast list if valid, otherwise return empty list
      synopsis: json['synopsis'] ?? '',
      director: json['director'] ?? '', // Read director
      duration: json['duration'] ?? 120, 
      screenshots: json['screenshots'] is List ? List<String>.from(json['screenshots']) : null,
      castDetails: json['castDetails'] is List ? List<Map<String, String>>.from(json['castDetails']) : null,
      youtubeKey: json['youtubeKey'],
    );
  }

// Extract actor names from API data
  static List<String> _extractCast(dynamic castData) {
    if (castData == null) return []; // No cast data
    try {
      if (castData is List) {
        return castData.take(3).map((actor) { // Take first 3 actors 
          if (actor is Map) return actor['name']?.toString() ?? '';// Get actor name
          return actor.toString(); // Convert actor to string
        }).where((name) => name.isNotEmpty).toList();
      }
    } catch (e) {
      print('Error extracting cast: $e'); // Debug error
    }
    return []; // Return empty list if extraction fails
  }

// Extract screenshot URLs from API data
  static List<String>? _extractScreenshots(dynamic screenshotData) {
    if (screenshotData == null) return null; // No screenshots available
    try {
      if (screenshotData is List) {
        return screenshotData
            .map((screenshot) => screenshot.toString()) // Convert each item to String
            .where((url) => url.isNotEmpty) // Remove empty URLs
            .toList(); // Convert to List<String>
      }
    } catch (e) {
      print('Error extracting screenshots: $e');
    }
    return null;
  }

// Extract detailed cast information
  static List<Map<String, String>>? _extractCastDetails(dynamic castDetailsData) {
    if (castDetailsData == null) return null; // No cast details
    try {
      if (castDetailsData is List) {
        return castDetailsData.take(4).map((actor) { // Take first 4 cast members 
          return {
            'name': actor['name']?.toString() ?? '', // Actor name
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