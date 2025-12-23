import 'package:flutter/material.dart';
import '../models/movie.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

const grey400 = Color(0xFFBDBDBD);
const grey600 = Color(0xFF757575);
const grey800 = Color(0xFF424242);

class MovieDetailsScreen extends StatefulWidget {
  final Movie movie;

  const MovieDetailsScreen({Key? key, required this.movie}) : super(key: key);

  @override
  State<MovieDetailsScreen> createState() => _MovieDetailsScreenState();
}

class _MovieDetailsScreenState extends State<MovieDetailsScreen> {
  bool isSaved = false;
  List<String> screenshots = [];
  List<Map<String, dynamic>> similarMovies = [];
  bool isLoading = true;
  Map<String, dynamic>? movieDetails;
  int likes = 0;
  int duration = 0;
  double rating = 0.0;
  String summary = '';
  List<Map<String, String>> castMembers = [];

  @override
  void initState() {
    super.initState();
    // Initialize with movie data
    rating = widget.movie.rating;
    duration = widget.movie.duration ?? 120;
    summary = widget.movie.synopsis ?? '';
    
    // Generate likes based on rating
    likes = (rating * 10000).toInt();
    
    // Save movie to history
    _saveToHistory();
    
    _fetchMovieDetails();
    _fetchSimilarMovies();
  }

  // Save movie to viewing history
  Future<void> _saveToHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final historyJson = prefs.getString('movie_history');
      List<dynamic> historyList = [];
      
      if (historyJson != null && historyJson.isNotEmpty) {
        historyList = json.decode(historyJson);
        
        // Remove if already exists
        historyList.removeWhere((movie) => movie['id'] == widget.movie.id);
      }
      
      // Add to beginning
      historyList.insert(0, {
        'id': widget.movie.id,
        'title': widget.movie.title,
        'year': widget.movie.year,
        'rating': widget.movie.rating,
        'poster': widget.movie.poster,
        'genres': widget.movie.genres,
        'cast': widget.movie.cast,
        'synopsis': widget.movie.synopsis ?? '',
        'duration': widget.movie.duration ?? 120,
      });
      
      // Keep only last 20 movies
      if (historyList.length > 20) {
        historyList = historyList.take(20).toList();
      }
      
      await prefs.setString('movie_history', json.encode(historyList));
      print(' Movie saved to history: ${widget.movie.title}');
    } catch (e) {
      print(' Error saving to history: $e');
    }
  }

  Future<void> _fetchMovieDetails() async {
    try {
      final proxyUrl = 'https://corsproxy.io/?';
      final url = 'https://yts.mx/api/v2/movie_details.json?movie_id=${widget.movie.id}&with_images=true&with_cast=true';
      final response = await http.get(
        Uri.parse('$proxyUrl${Uri.encodeComponent(url)}'),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final movieData = data['data']['movie'];
        
        // Extract screenshots from YTS API
        final screenshotsData = movieData['medium_screenshots'] ?? [];
        final List<String> screenshotUrls = [];
        
        if (screenshotsData is List && screenshotsData.isNotEmpty) {
          for (var screenshot in screenshotsData) {
            if (screenshot is Map && screenshot['image'] != null) {
              screenshotUrls.add(screenshot['image'].toString());
            }
          }
        }
        
        // Extract movie info
        final runtime = movieData['runtime'] ?? widget.movie.duration ?? 120;
        final movieRating = (movieData['rating'] as num?)?.toDouble() ?? widget.movie.rating;
        final synopsis = movieData['synopsis']?.toString() ?? widget.movie.synopsis ?? '';
        final likeCount = movieData['like_count'] ?? (movieRating * 10000).toInt();
        
        // Extract cast from YTS API
        List<Map<String, String>> fetchedCast = [];
        try {
          final castData = movieData['cast'] ?? [];
          if (castData is List && castData.isNotEmpty) {
            for (var i = 0; i < castData.length && i < 6; i++) {
              final castMember = castData[i];
              if (castMember is Map) {
                final name = castMember['name']?.toString() ?? 'Unknown Actor';
                final character = castMember['character_name']?.toString() ?? 'Unknown Character';
                
                // Use TMDB API to get actor image
                String imageUrl = await _getActorImage(name);
                
                fetchedCast.add({
                  'name': name,
                  'character': character,
                  'image': imageUrl,
                });
              }
            }
          }
        } catch (e) {
          print('Error parsing cast: $e');
        }

        // Get fallback screenshots if needed
        List<String> finalScreenshots = screenshotUrls;
        List<Map<String, String>> finalCast = fetchedCast;
        
        if (screenshotUrls.isEmpty) {
          finalScreenshots = await _getMovieScreenshotsFromTMDB(widget.movie.title);
        }
        
        if (fetchedCast.isEmpty) {
          finalCast = await _getFallbackCast(widget.movie.title);
        }

        setState(() {
          movieDetails = movieData;
          screenshots = finalScreenshots;
          duration = runtime;
          rating = movieRating;
          summary = synopsis;
          likes = likeCount;
          castMembers = finalCast;
          isLoading = false;
        });
      } else {
        // If YTS API fails, try TMDB
        await _fetchFromTMDB();
      }
    } catch (e) {
      print('Error fetching movie details from YTS: $e');
      // Try TMDB as fallback
      await _fetchFromTMDB();
    }
  }

  // Get actor image from TMDB
  Future<String> _getActorImage(String actorName) async {
    try {
      final encodedName = Uri.encodeComponent(actorName);
      final proxyUrl = 'https://corsproxy.io/?';
      final url = 'https://api.themoviedb.org/3/search/person?api_key=15d2ea6d0dc1d476efbca3eba2b9bbfb&query=$encodedName';
      
      final response = await http.get(
        Uri.parse('$proxyUrl${Uri.encodeComponent(url)}'),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final results = data['results'] as List?;
        if (results != null && results.isNotEmpty) {
          final profilePath = results[0]['profile_path']?.toString();
          if (profilePath != null && profilePath.isNotEmpty) {
            return 'https://image.tmdb.org/t/p/w500$profilePath';
          }
        }
      }
    } catch (e) {
      print('Error fetching actor image: $e');
    }
    
    // Fallback to generic image
    return 'https://image.tmdb.org/t/p/w500/wwemzKWzjKYJFfCeiB57q3r4Bcm.png';
  }

  // Get movie screenshots from TMDB
  Future<List<String>> _getMovieScreenshotsFromTMDB(String movieTitle) async {
    try {
      final encodedTitle = Uri.encodeComponent(movieTitle);
      final proxyUrl = 'https://corsproxy.io/?';
      final searchUrl = 'https://api.themoviedb.org/3/search/movie?api_key=15d2ea6d0dc1d476efbca3eba2b9bbfb&query=$encodedTitle';
      
      final searchResponse = await http.get(
        Uri.parse('$proxyUrl${Uri.encodeComponent(searchUrl)}'),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      );

      if (searchResponse.statusCode == 200) {
        final searchData = json.decode(searchResponse.body);
        final results = searchData['results'] as List?;
        if (results != null && results.isNotEmpty) {
          final movieId = results[0]['id'];
          
          // Get images for this movie
          final imagesUrl = 'https://api.themoviedb.org/3/movie/$movieId/images?api_key=15d2ea6d0dc1d476efbca3eba2b9bbfb';
          final imagesResponse = await http.get(
            Uri.parse('$proxyUrl${Uri.encodeComponent(imagesUrl)}'),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
          );

          if (imagesResponse.statusCode == 200) {
            final imagesData = json.decode(imagesResponse.body);
            final backdrops = imagesData['backdrops'] as List?;
            if (backdrops != null && backdrops.isNotEmpty) {
              final screenshots = <String>[];
              for (var i = 0; i < backdrops.length && i < 3; i++) {
                final filePath = backdrops[i]['file_path']?.toString();
                if (filePath != null && filePath.isNotEmpty) {
                  screenshots.add('https://image.tmdb.org/t/p/w500$filePath');
                }
              }
              if (screenshots.isNotEmpty) {
                return screenshots;
              }
            }
          }
        }
      }
    } catch (e) {
      print('Error fetching screenshots from TMDB: $e');
    }
    
    // Default screenshots
    return [
      'https://image.tmdb.org/t/p/w500/6DrHO1jr3qVrViUO6s6kFiAGM7.jpg',
      'https://image.tmdb.org/t/p/w500/v28T5F1IygM8vXWZIycfNEm3xcL.jpg',
      'https://image.tmdb.org/t/p/w500/8Gxv8gSFCU0XGDykEGv7zR1n8ua.jpg',
    ];
  }

  // Get fallback cast from TMDB
  Future<List<Map<String, String>>> _getFallbackCast(String movieTitle) async {
    try {
      final encodedTitle = Uri.encodeComponent(movieTitle);
      final proxyUrl = 'https://corsproxy.io/?';
      final searchUrl = 'https://api.themoviedb.org/3/search/movie?api_key=15d2ea6d0dc1d476efbca3eba2b9bbfb&query=$encodedTitle';
      
      final searchResponse = await http.get(
        Uri.parse('$proxyUrl${Uri.encodeComponent(searchUrl)}'),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      );

      if (searchResponse.statusCode == 200) {
        final searchData = json.decode(searchResponse.body);
        final results = searchData['results'] as List?;
        if (results != null && results.isNotEmpty) {
          final movieId = results[0]['id'];
          
          // Get cast for this movie
          final creditsUrl = 'https://api.themoviedb.org/3/movie/$movieId/credits?api_key=15d2ea6d0dc1d476efbca3eba2b9bbfb';
          final creditsResponse = await http.get(
            Uri.parse('$proxyUrl${Uri.encodeComponent(creditsUrl)}'),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
          );

          if (creditsResponse.statusCode == 200) {
            final creditsData = json.decode(creditsResponse.body);
            final castList = creditsData['cast'] as List?;
            if (castList != null && castList.isNotEmpty) {
              final cast = <Map<String, String>>[];
              for (var i = 0; i < castList.length && i < 6; i++) {
                final castMember = castList[i];
                final name = castMember['name']?.toString() ?? 'Unknown Actor';
                final character = castMember['character']?.toString() ?? 'Unknown Character';
                final profilePath = castMember['profile_path']?.toString();
                
                String imageUrl = 'https://image.tmdb.org/t/p/w500/wwemzKWzjKYJFfCeiB57q3r4Bcm.png';
                if (profilePath != null && profilePath.isNotEmpty) {
                  imageUrl = 'https://image.tmdb.org/t/p/w500$profilePath';
                }
                
                cast.add({
                  'name': name,
                  'character': character,
                  'image': imageUrl,
                });
              }
              return cast;
            }
          }
        }
      }
    } catch (e) {
      print('Error fetching cast from TMDB: $e');
    }
    
    // Default cast
    return [
      {
        'name': 'Lead Actor',
        'character': 'Main Character',
        'image': 'https://image.tmdb.org/t/p/w500/wwemzKWzjKYJFfCeiB57q3r4Bcm.png',
      },
      {
        'name': 'Supporting Actor',
        'character': 'Supporting Role',
        'image': 'https://image.tmdb.org/t/p/w500/wwemzKWzjKYJFfCeiB57q3r4Bcm.png',
      },
      {
        'name': 'Female Lead',
        'character': 'Female Lead',
        'image': 'https://image.tmdb.org/t/p/w500/wwemzKWzjKYJFfCeiB57q3r4Bcm.png',
      },
    ];
  }

  // Fetch from TMDB as fallback
  Future<void> _fetchFromTMDB() async {
    try {
      final encodedTitle = Uri.encodeComponent(widget.movie.title);
      final proxyUrl = 'https://corsproxy.io/?';
      final url = 'https://api.themoviedb.org/3/search/movie?api_key=15d2ea6d0dc1d476efbca3eba2b9bbfb&query=$encodedTitle&year=${widget.movie.year}';
      
      final response = await http.get(
        Uri.parse('$proxyUrl${Uri.encodeComponent(url)}'),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final results = data['results'] as List?;
        if (results != null && results.isNotEmpty) {
          final movie = results[0];
          final movieId = movie['id'];
          
          // Get movie details
          final detailsUrl = 'https://api.themoviedb.org/3/movie/$movieId?api_key=15d2ea6d0dc1d476efbca3eba2b9bbfb';
          final detailsResponse = await http.get(
            Uri.parse('$proxyUrl${Uri.encodeComponent(detailsUrl)}'),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
          );

          if (detailsResponse.statusCode == 200) {
            final detailsData = json.decode(detailsResponse.body);
            
            // Fetch screenshots and cast in parallel
            final screenshotsFuture = _getMovieScreenshotsFromTMDB(widget.movie.title);
            final castFuture = _getFallbackCast(widget.movie.title);
            
            final screenshots = await screenshotsFuture;
            final cast = await castFuture;
            
            setState(() {
              this.screenshots = screenshots;
              duration = detailsData['runtime'] ?? widget.movie.duration ?? 120;
              rating = (detailsData['vote_average'] as num?)?.toDouble() ?? widget.movie.rating;
              summary = detailsData['overview']?.toString() ?? widget.movie.synopsis ?? '';
              likes = (rating * 10000).toInt();
              castMembers = cast;
              isLoading = false;
            });
            return;
          }
        }
      }
      
      // If TMDB fails, use default data
      _useDefaultData();
      
    } catch (e) {
      print('Error fetching from TMDB: $e');
      _useDefaultData();
    }
  }

  void _useDefaultData() {
    final defaultScreenshots = [
      'https://image.tmdb.org/t/p/w500/6DrHO1jr3qVrViUO6s6kFiAGM7.jpg',
      'https://image.tmdb.org/t/p/w500/v28T5F1IygM8vXWZIycfNEm3xcL.jpg',
      'https://image.tmdb.org/t/p/w500/8Gxv8gSFCU0XGDykEGv7zR1n8ua.jpg',
    ];
    
    final defaultCast = [
      {
        'name': 'Lead Actor',
        'character': 'Main Character',
        'image': 'https://image.tmdb.org/t/p/w500/wwemzKWzjKYJFfCeiB57q3r4Bcm.png',
      },
      {
        'name': 'Supporting Actor',
        'character': 'Supporting Role',
        'image': 'https://image.tmdb.org/t/p/w500/wwemzKWzjKYJFfCeiB57q3r4Bcm.png',
      },
      {
        'name': 'Female Lead',
        'character': 'Female Lead',
        'image': 'https://image.tmdb.org/t/p/w500/wwemzKWzjKYJFfCeiB57q3r4Bcm.png',
      },
    ];
    
    setState(() {
      screenshots = defaultScreenshots;
      castMembers = defaultCast;
      isLoading = false;
    });
  }

  Future<void> _fetchSimilarMovies() async {
    try {
      // Try YTS API first
      final proxyUrl = 'https://corsproxy.io/?';
      final url = 'https://yts.mx/api/v2/movie_suggestions.json?movie_id=${widget.movie.id}';
      final response = await http.get(
        Uri.parse('$proxyUrl${Uri.encodeComponent(url)}'),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final movies = data['data']['movies'] as List?;
        
        if (movies != null && movies.isNotEmpty) {
          final similarList = <Map<String, dynamic>>[];
          
          // Get top 4 similar movies
          for (var i = 0; i < movies.length && i < 4; i++) {
            final movie = movies[i];
            if (movie['id'] != widget.movie.id) {
              similarList.add({
                'id': movie['id'],
                'title': movie['title'],
                'year': movie['year'],
                'rating': (movie['rating'] as num?)?.toDouble() ?? 7.0,
                'poster': movie['medium_cover_image'] ?? movie['large_cover_image'] ?? widget.movie.poster,
                'genres': movie['genres'] is List ? (movie['genres'] as List<dynamic>).map((g) => g.toString()).toList() : [],
              });
            }
          }
          
          if (similarList.isNotEmpty) {
            setState(() {
              similarMovies = similarList;
            });
            return;
          }
        }
      }
      
      // If YTS fails or no similar movies, try TMDB
      await _fetchSimilarMoviesFromTMDB();
      
    } catch (e) {
      print('Error fetching similar movies from YTS: $e');
      // Try TMDB as fallback
      await _fetchSimilarMoviesFromTMDB();
    }
  }

  Future<void> _fetchSimilarMoviesFromTMDB() async {
    try {
      final encodedTitle = Uri.encodeComponent(widget.movie.title);
      final proxyUrl = 'https://corsproxy.io/?';
      
      // First search for the movie to get its ID
      final searchUrl = 'https://api.themoviedb.org/3/search/movie?api_key=15d2ea6d0dc1d476efbca3eba2b9bbfb&query=$encodedTitle&year=${widget.movie.year}';
      final searchResponse = await http.get(
        Uri.parse('$proxyUrl${Uri.encodeComponent(searchUrl)}'),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      );

      if (searchResponse.statusCode == 200) {
        final searchData = json.decode(searchResponse.body);
        final results = searchData['results'] as List?;
        if (results != null && results.isNotEmpty) {
          final movieId = results[0]['id'];
          
          // Get similar movies from TMDB
          final similarUrl = 'https://api.themoviedb.org/3/movie/$movieId/similar?api_key=15d2ea6d0dc1d476efbca3eba2b9bbfb';
          final similarResponse = await http.get(
            Uri.parse('$proxyUrl${Uri.encodeComponent(similarUrl)}'),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
          );

          if (similarResponse.statusCode == 200) {
            final similarData = json.decode(similarResponse.body);
            final similarResults = similarData['results'] as List?;
            
            if (similarResults != null && similarResults.isNotEmpty) {
              final similarList = <Map<String, dynamic>>[];
              
              for (var i = 0; i < similarResults.length && i < 4; i++) {
                final movie = similarResults[i];
                final title = movie['title']?.toString() ?? 'Unknown Movie';
                final posterPath = movie['poster_path']?.toString();
                
                similarList.add({
                  'id': movie['id'] ?? 0,
                  'title': title,
                  'year': movie['release_date']?.toString().substring(0, 4) ?? '2023',
                  'rating': (movie['vote_average'] as num?)?.toDouble() ?? 7.0,
                  'poster': posterPath != null 
                      ? 'https://image.tmdb.org/t/p/w500$posterPath'
                      : 'https://image.tmdb.org/t/p/w500/wwemzKWzjKYJFfCeiB57q3r4Bcm.png',
                  'genres': [],
                });
              }
              
              setState(() {
                similarMovies = similarList;
              });
              return;
            }
          }
        }
      }
      
      // If no similar movies found, use genre-based fallback
      _setGenreBasedSimilarMovies();
      
    } catch (e) {
      print('Error fetching similar movies from TMDB: $e');
      _setGenreBasedSimilarMovies();
    }
  }

  void _setGenreBasedSimilarMovies() {
    final currentGenres = widget.movie.genres;
    
    // Different movies for different genres
    Map<String, List<Map<String, dynamic>>> genreMovies = {
      'Action': [
        {
          'id': 1001,
          'title': 'JOHN WICK: CHAPTER 4',
          'year': 2023,
          'rating': 7.7,
          'poster': 'https://image.tmdb.org/t/p/w500/vZloFAK7NmvMGKE7VkF5UHaz0I.jpg',
          'genres': ['Action', 'Thriller'],
        },
        {
          'id': 1002,
          'title': 'MISSION: IMPOSSIBLE 7',
          'year': 2023,
          'rating': 7.5,
          'poster': 'https://image.tmdb.org/t/p/w500/NNxYkU70HPurnNCSiCjYAmacwm.jpg',
          'genres': ['Action', 'Adventure'],
        },
        {
          'id': 1003,
          'title': 'THE BATMAN',
          'year': 2022,
          'rating': 7.8,
          'poster': 'https://image.tmdb.org/t/p/w500/seyWFgGInaLqW7nOZvu0V95aOx8.jpg',
          'genres': ['Action', 'Crime'],
        },
        {
          'id': 1004,
          'title': 'TOP GUN: MAVERICK',
          'year': 2022,
          'rating': 8.2,
          'poster': 'https://image.tmdb.org/t/p/w500/62HCnUTziyWcpDaBO2i1DX17ljH.jpg',
          'genres': ['Action', 'Drama'],
        },
      ],
      'Drama': [
        {
          'id': 2001,
          'title': 'THE SHAWSHANK REDEMPTION',
          'year': 1994,
          'rating': 9.3,
          'poster': 'https://image.tmdb.org/t/p/w500/q6y0Go1tsGEsmtFryDOJo3dEmqu.jpg',
          'genres': ['Drama'],
        },
        {
          'id': 2002,
          'title': 'THE GODFATHER',
          'year': 1972,
          'rating': 9.2,
          'poster': 'https://image.tmdb.org/t/p/w500/3bhkrj58Vtu7enYsRolD1fZdja1.jpg',
          'genres': ['Crime', 'Drama'],
        },
        {
          'id': 2003,
          'title': 'FORREST GUMP',
          'year': 1994,
          'rating': 8.8,
          'poster': 'https://image.tmdb.org/t/p/w500/saHP97rTPS5eLmrLQEcANmKrsFl.jpg',
          'genres': ['Drama', 'Romance'],
        },
        {
          'id': 2004,
          'title': 'THE GREEN MILE',
          'year': 1999,
          'rating': 8.6,
          'poster': 'https://image.tmdb.org/t/p/w500/velWPhVMQeQKcxggNEU8YmIo52R.jpg',
          'genres': ['Crime', 'Drama'],
        },
      ],
      'Comedy': [
        {
          'id': 3001,
          'title': 'SUPERBAD',
          'year': 2007,
          'rating': 7.6,
          'poster': 'https://image.tmdb.org/t/p/w500/ek8e8txUyUwd2BNqj6lFEerJXHg.jpg',
          'genres': ['Comedy'],
        },
        {
          'id': 3002,
          'title': 'THE HANGOVER',
          'year': 2009,
          'rating': 7.7,
          'poster': 'https://image.tmdb.org/t/p/w500/uluhlXubGu1VxU63X9VHCLWDAYP.jpg',
          'genres': ['Comedy'],
        },
        {
          'id': 3003,
          'title': 'BRIDESMAIDS',
          'year': 2011,
          'rating': 6.8,
          'poster': 'https://image.tmdb.org/t/p/w500/wjVK0Tot8bY0HoSFmQ6sYQsHc7H.jpg',
          'genres': ['Comedy', 'Romance'],
        },
        {
          'id': 3004,
          'title': 'STEP BROTHERS',
          'year': 2008,
          'rating': 6.9,
          'poster': 'https://image.tmdb.org/t/p/w500/dT7Vv9k1PAD2qQbC6OA7jZXC2bF.jpg',
          'genres': ['Comedy'],
        },
      ],
      'Sci-Fi': [
        {
          'id': 4001,
          'title': 'AVATAR: THE WAY OF WATER',
          'year': 2022,
          'rating': 7.7,
          'poster': 'https://image.tmdb.org/t/p/w500/94xxm5701CzOdJdUEdIuwqZaowx.jpg',
          'genres': ['Action', 'Adventure', 'Sci-Fi'],
        },
        {
          'id': 4002,
          'title': 'DUNE',
          'year': 2021,
          'rating': 8.0,
          'poster': 'https://image.tmdb.org/t/p/w500/d5NXSklXo0qyIYkgV94XAgMIckC.jpg',
          'genres': ['Adventure', 'Drama', 'Sci-Fi'],
        },
        {
          'id': 4003,
          'title': 'INTERSTELLAR',
          'year': 2014,
          'rating': 8.6,
          'poster': 'https://image.tmdb.org/t/p/w500/gEU2QniE6E77NI6lCU6MxlNBvIx.jpg',
          'genres': ['Adventure', 'Drama', 'Sci-Fi'],
        },
        {
          'id': 4004,
          'title': 'THE MATRIX',
          'year': 1999,
          'rating': 8.7,
          'poster': 'https://image.tmdb.org/t/p/w500/f89U3ADr1oiB1s9GkdPOEpXUk5H.jpg',
          'genres': ['Action', 'Sci-Fi'],
        },
      ],
      'Horror': [
        {
          'id': 5001,
          'title': 'THE CONJURING',
          'year': 2013,
          'rating': 7.5,
          'poster': 'https://image.tmdb.org/t/p/w500/wVYREutTvI2tmxr6ujrHT704wGF.jpg',
          'genres': ['Horror', 'Thriller'],
        },
        {
          'id': 5002,
          'title': 'A QUIET PLACE',
          'year': 2018,
          'rating': 7.5,
          'poster': 'https://image.tmdb.org/t/p/w500/nAU74GmpUk7t5iklEp3bufwDq4n.jpg',
          'genres': ['Drama', 'Horror', 'Sci-Fi'],
        },
        {
          'id': 5003,
          'title': 'GET OUT',
          'year': 2017,
          'rating': 7.7,
          'poster': 'https://image.tmdb.org/t/p/w500/tFXcEccSQMf3lfhfXKSU9iRBpa3.jpg',
          'genres': ['Horror', 'Mystery', 'Thriller'],
        },
        {
          'id': 5004,
          'title': 'HEREDITARY',
          'year': 2018,
          'rating': 7.3,
          'poster': 'https://image.tmdb.org/t/p/w500/lHV8HHlhwNup2VbpiACtlKzaGkR.jpg',
          'genres': ['Drama', 'Horror', 'Mystery'],
        },
      ],
    };

    // Find matching genre or use default
    String mainGenre = 'Action'; // default
    for (final genre in currentGenres) {
      if (genreMovies.containsKey(genre)) {
        mainGenre = genre;
        break;
      }
    }

    // If no matching genre, try to find best match
    if (!genreMovies.containsKey(mainGenre)) {
      for (final genreKey in genreMovies.keys) {
        if (currentGenres.any((g) => g.toLowerCase().contains(genreKey.toLowerCase()) ||
            genreKey.toLowerCase().contains(g.toLowerCase()))) {
          mainGenre = genreKey;
          break;
        }
      }
    }

    setState(() {
      similarMovies = genreMovies[mainGenre] ?? genreMovies['Action']!;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Split long titles into multiple lines
    List<String> titleLines = _splitTitle(widget.movie.title);

    return Scaffold(
      backgroundColor: Colors.black,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: MediaQuery.of(context).size.height * 0.7,
            stretch: true,
            pinned: true,
            backgroundColor: Colors.black,
            flexibleSpace: FlexibleSpaceBar(
              stretchModes: const [
                StretchMode.zoomBackground,
                StretchMode.blurBackground,
              ],
              background: Stack(
                fit: StackFit.expand,
                children: [
                  // Movie poster background
                  Image.network(
                    widget.movie.poster.isNotEmpty
                        ? widget.movie.poster
                        : 'https://image.tmdb.org/t/p/original/wwemzKWzjKYJFfCeiB57q3r4Bcm.png',
                    fit: BoxFit.cover,
                  ),
                  
                  // Gradient overlay
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.transparent,
                          Colors.black.withOpacity(0.3),
                          Colors.black.withOpacity(0.6),
                          Colors.black.withOpacity(0.8),
                          Colors.black,
                        ],
                        stops: const [0.0, 0.3, 0.5, 0.7, 0.85, 1.0],
                      ),
                    ),
                  ),
                  
                  Center(
                    child: Image.asset(
                      'assets/images/run.png', 
                      width: 80,
                      height: 80,
                    ),
                  ),
                ],
              ),
            ),
            leading: IconButton(
              icon: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.5),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.arrow_back,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              onPressed: () => Navigator.pop(context),
            ),
            actions: [
              IconButton(
                icon: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.5),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isSaved ? Icons.bookmark : Icons.bookmark_border,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
                onPressed: () {
                  setState(() {
                    isSaved = !isSaved;
                  });
                },
              ),
            ],
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // MOVIE TITLE AND YEAR
                  Center(
                    child: Column(
                      children: [
                        for (int i = 0; i < titleLines.length; i++)
                          Text(
                            titleLines[i].toUpperCase(),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: titleLines.length > 2 ? 24 : 28,
                              fontWeight: FontWeight.bold,
                              height: 1.1,
                            ),
                          ),
                        const SizedBox(height: 10),
                        Text(
                          widget.movie.year.toString(),
                          style: TextStyle(
                            color: grey400,
                            fontSize: 22,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 30),

                  // WATCH Button
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFE50914),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      onPressed: () {
                        _playMovie(widget.movie.id);
                      },
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.play_arrow, color: Colors.white, size: 28),
                          SizedBox(width: 12),
                          Text(
                            'WATCH',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 30),

                  // Stats: Likes, Duration, Rating
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        width: 100,
                        height: 50,
                        decoration: BoxDecoration(
                          color: Colors.grey[900],
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: Colors.grey[800]!,
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            // Heart icon
                            const Icon(
                              Icons.favorite,
                              color: Colors.yellow,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            // Likes number
                            Text(
                              likes.toString(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      
                      Container(
                        width: 100,
                        height: 50,
                        decoration: BoxDecoration(
                          color: Colors.grey[900],
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: Colors.grey[800]!,
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            // Clock icon
                            const Icon(
                              Icons.access_time,
                              color: Colors.yellow,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            // Duration number
                            Text(
                              '$duration min',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      
                      Container(
                        width: 100,
                        height: 50,
                        decoration: BoxDecoration(
                          color: Colors.grey[900],
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: Colors.grey[800]!,
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.star,
                              color: Colors.yellow,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              rating.toStringAsFixed(1),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 40),

                  if (screenshots.isNotEmpty) ...[
                    const Text(
                      'Screenshots',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 15),
                    Column(
                      children: screenshots.take(3).map((imageUrl) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 15),
                          child: _buildScreenshot(imageUrl: imageUrl),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 40),
                  ],

                  const Text(
                    'Similar',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 15),
                  
                  similarMovies.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.symmetric(vertical: 20),
                          child: Center(
                            child: Text(
                              'No similar movies available',
                              style: TextStyle(color: grey400, fontSize: 16),
                            ),
                          ),
                        )
                      : GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 20,
                            mainAxisSpacing: 20,
                            childAspectRatio: 0.7,
                          ),
                          itemCount: similarMovies.length,
                          itemBuilder: (context, index) {
                            final movie = similarMovies[index];
                            return _buildSimilarMovieCard(
                              movieData: movie,
                            );
                          },
                        ),

                  const SizedBox(height: 40),
                  
                  // SUMMARY SECTION
                  const Text(
                    'Summary',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 15),
                  
                  Container(
                    width: double.infinity,
                    child: Text(
                      summary,
                      style: TextStyle(
                        color: grey400,
                        fontSize: 16,
                        height: 1.6,
                      ),
                      textAlign: TextAlign.justify,
                    ),
                  ),

                  const SizedBox(height: 40),

                  // CAST SECTION - Real cast with images
                  const Text(
                    'Cast',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 15),

                  Column(
                    children: castMembers.take(6).map((cast) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 15),
                        child: _buildCastCard(
                          name: cast['name']!,
                          character: cast['character']!,
                          imageUrl: cast['image']!,
                        ),
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 40),
                  
                  // GENRES SECTION
                  const Text(
                    'Genres',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 15),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: widget.movie.genres.map((genre) {
                      return Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 10),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1A1A1A),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: grey800,
                            width: 1,
                          ),
                        ),
                        child: Text(
                          genre.toUpperCase(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 60),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatColumn({required String value, required String label}) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 32,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            color: grey400,
            fontSize: 14,
            letterSpacing: 1.5,
          ),
        ),
      ],
    );
  }

  Widget _buildCastCard({
    required String name,
    required String character,
    required String imageUrl,
  }) {
    return Container(
      height: 100,
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A1A),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.grey[800]!,
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                bottomLeft: Radius.circular(12),
              ),
              image: DecorationImage(
                image: NetworkImage(imageUrl),
                fit: BoxFit.cover,
              ),
            ),
          ),
          
          const SizedBox(width: 15),
          
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Name: $name',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  
                  const SizedBox(height: 8),
                  
                  Text(
                    'Character: $character',
                    style: TextStyle(
                      color: grey400,
                      fontSize: 14,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSimilarMovieCard({
    required Map<String, dynamic> movieData,
  }) {
    return GestureDetector(
      onTap: () {
        final similarMovie = Movie(
          id: movieData['id'],
          title: movieData['title'],
          year: movieData['year'],
          rating: movieData['rating'],
          poster: movieData['poster'],
          genres: movieData['genres'] is List ? List<String>.from(movieData['genres']) : [],
          cast: [],
          synopsis: '',
          director: '',
        );
        
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => MovieDetailsScreen(movie: similarMovie),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.3),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Stack(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                movieData['poster'],
                width: double.infinity,
                height: double.infinity,
                fit: BoxFit.cover,
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return Center(
                    child: CircularProgressIndicator(
                      value: loadingProgress.expectedTotalBytes != null
                          ? loadingProgress.cumulativeBytesLoaded /
                              loadingProgress.expectedTotalBytes!
                          : null,
                      color: Colors.yellow,
                    ),
                  );
                },
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    color: Colors.grey[900],
                    child: const Center(
                      child: Icon(
                        Icons.movie,
                        color: Colors.grey,
                        size: 50,
                      ),
                    ),
                  );
                },
              ),
            ),
            
            Positioned(
              top: 10,
              left: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.7),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      movieData['rating'].toStringAsFixed(1),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.star,
                      color: Colors.yellow,
                      size: 14,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<String> _splitTitle(String title) {
    final words = title.split(' ');
    if (words.length <= 3) {
      return [title];
    }
    
    List<String> lines = [];
    String currentLine = '';
    
    for (final word in words) {
      if ((currentLine + ' ' + word).length > 20 && currentLine.isNotEmpty) {
        lines.add(currentLine.trim());
        currentLine = word;
      } else {
        currentLine += ' $word';
      }
    }
    
    if (currentLine.isNotEmpty) {
      lines.add(currentLine.trim());
    }
    
    return lines.length <= 3 ? lines : [title];
  }

  Widget _buildScreenshot({required String imageUrl}) {
    return Container(
      width: double.infinity,
      height: 200,
      margin: const EdgeInsets.only(bottom: 15),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        image: DecorationImage(
          image: NetworkImage(imageUrl),
          fit: BoxFit.cover,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.5),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
    );
  }

  void _playMovie(int movieId) async {
    try {
      final proxyUrl = 'https://corsproxy.io/?';
      final url = 'https://yts.mx/api/v2/movie_details.json?movie_id=$movieId';
      final response = await http.get(
        Uri.parse('$proxyUrl${Uri.encodeComponent(url)}'),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final movieData = data['data']['movie'];
        final torrents = movieData['torrents'] as List?;
        
        if (torrents != null && torrents.isNotEmpty) {
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              backgroundColor: Colors.black,
              title: const Text(
                'DOWNLOAD OPTIONS',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: SizedBox(
                height: 200,
                child: ListView.builder(
                  itemCount: torrents.length,
                  itemBuilder: (context, index) {
                    final torrent = torrents[index];
                    final quality = torrent['quality'];
                    final size = torrent['size'];
                    
                    return ListTile(
                      leading: const Icon(Icons.download, color: Colors.yellow),
                      title: Text(
                        '$quality QUALITY',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      subtitle: Text(
                        'Size: $size',
                        style: TextStyle(color: grey400),
                      ),
                      onTap: () {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Starting $quality download...'),
                            backgroundColor: Colors.green,
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text(
                    'CANCEL',
                    style: TextStyle(color: grey400),
                  ),
                ),
              ],
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No download available for this movie'),
              backgroundColor: Colors.orange,
            ),
          );
        }
      }
    } catch (e) {
      print('Error playing movie: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Error loading movie data'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}