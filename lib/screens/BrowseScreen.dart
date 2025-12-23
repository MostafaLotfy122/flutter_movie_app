import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../models/movie.dart';
import 'movie_details_screen.dart';
import 'home_screen.dart';
import 'SearchScreen.dart';
import 'profile_page.dart';  

class BrowseScreen extends StatefulWidget {
  const BrowseScreen({Key? key}) : super(key: key);

  @override
  State<BrowseScreen> createState() => _BrowseScreenState();
}

class _BrowseScreenState extends State<BrowseScreen> {
  List<String> categories = [
    'Action',
    'Adventure',
    'Animation',
    'Comedy',
    'Crime',
    'Documentary',
    'Drama',
    'Family',
    'Fantasy',
    'History',
    'Horror',
    'Music',
    'Mystery',
    'Romance',
    'Sci-Fi',
    'Thriller',
    'War',
    'Western'
  ];
  
  String selectedCategory = 'Action';
  List<Movie> movies = [];
  bool isLoading = true;
  bool isError = false;
  int _selectedNavIndex = 2; 

  @override
  void initState() {
    super.initState();
    _fetchMoviesByCategory(selectedCategory);
  }

  Future<void> _fetchMoviesByCategory(String category) async {
    setState(() {
      isLoading = true;
      isError = false;
    });

    try {
      final proxyUrl = 'https://corsproxy.io/?';
      
      // Try YTS API first for genre-based movies
      final ytsUrl = 'https://yts.mx/api/v2/list_movies.json?genre=$category&limit=20';
      final response = await http.get(
        Uri.parse('$proxyUrl${Uri.encodeComponent(ytsUrl)}'),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final moviesData = data['data']['movies'] as List?;
        
        if (moviesData != null && moviesData.isNotEmpty) {
          final fetchedMovies = <Movie>[];
          
          for (var movie in moviesData) {
            fetchedMovies.add(Movie(
              id: movie['id'] ?? 0,
              title: movie['title'] ?? 'Unknown Title',
              year: movie['year'] ?? 2023,
              rating: (movie['rating'] as num?)?.toDouble() ?? 7.0,
              poster: movie['medium_cover_image'] ?? 
                      movie['large_cover_image'] ?? 
                      'https://image.tmdb.org/t/p/w500/wwemzKWzjKYJFfCeiB57q3r4Bcm.png',
              genres: movie['genres'] is List 
                  ? (movie['genres'] as List<dynamic>).map((g) => g.toString()).toList()
                  : [category],
              cast: _extractCastFromJson(movie),
              synopsis: movie['synopsis'] ?? 'No description available.',
              duration: movie['runtime'] ?? 120,
              director: '', 
            ));
          }
          
          setState(() {
            movies = fetchedMovies;
            isLoading = false;
          });
          return;
        }
      }
      
      await _fetchMoviesFromTMDB(category);
      
    } catch (e) {
      print('Error fetching movies from YTS: $e');
      await _fetchMoviesFromTMDB(category);
    }
  }

  // Helper function to extract cast from YTS JSON
  List<String> _extractCastFromJson(Map<String, dynamic> movieJson) {
    try {
      final cast = movieJson['cast'] as List?;
      if (cast != null && cast.isNotEmpty) {
        return cast.take(3).map((actor) {
          if (actor is Map) {
            return actor['name']?.toString() ?? '';
          }
          return actor.toString();
        }).where((name) => name.isNotEmpty).toList();
      }
    } catch (e) {
      print('Error extracting cast: $e');
    }
    return [];
  }

  Future<void> _fetchMoviesFromTMDB(String category) async {
    try {
      final proxyUrl = 'https://corsproxy.io/?';
      final genreId = _getTMDBGenreId(category);
      
      final url = 'https://api.themoviedb.org/3/discover/movie?api_key=15d2ea6d0dc1d476efbca3eba2b9bbfb&with_genres=$genreId&sort_by=popularity.desc&page=1';
      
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
          final fetchedMovies = <Movie>[];
          
          for (var movie in results) {
            int? year;
            final releaseDate = movie['release_date']?.toString();
            if (releaseDate != null && releaseDate.length >= 4) {
              try {
                year = int.tryParse(releaseDate.substring(0, 4));
              } catch (e) {
                print('Error parsing year: $e');
              }
            }
            
            fetchedMovies.add(Movie(
              id: movie['id'] ?? 0,
              title: movie['title'] ?? 'Unknown Title',
              year: year ?? 2023,
              rating: (movie['vote_average'] as num?)?.toDouble() ?? 7.0,
              poster: movie['poster_path'] != null
                  ? 'https://image.tmdb.org/t/p/w500${movie['poster_path']}'
                  : 'https://image.tmdb.org/t/p/w500/wwemzKWzjKYJFfCeiB57q3r4Bcm.png',
              genres: [category],
              cast: [], 
              synopsis: movie['overview'] ?? 'No description available.',
              duration: 120,
              director: '',
            ));
          }
          
          setState(() {
            movies = fetchedMovies;
            isLoading = false;
          });
          return;
        }
      }
      
      // If both APIs fail, show fallback data
      _showFallbackMovies(category);
      
    } catch (e) {
      print('Error fetching movies from TMDB: $e');
      _showFallbackMovies(category);
    }
  }

  int _getTMDBGenreId(String category) {
    final genreMap = {
      'Action': 28,
      'Adventure': 12,
      'Animation': 16,
      'Comedy': 35,
      'Crime': 80,
      'Documentary': 99,
      'Drama': 18,
      'Family': 10751,
      'Fantasy': 14,
      'History': 36,
      'Horror': 27,
      'Music': 10402,
      'Mystery': 9648,
      'Romance': 10749,
      'Sci-Fi': 878,
      'Thriller': 53,
      'War': 10752,
      'Western': 37,
    };
    
    return genreMap[category] ?? 28; // Default to Action
  }

  void _showFallbackMovies(String category) {
    // Fallback movie data for each category
    Map<String, List<Movie>> fallbackMovies = {
      'Action': [
        Movie(
          id: 1,
          title: 'JOHN WICK: CHAPTER 4',
          year: 2023,
          rating: 7.7,
          poster: 'https://image.tmdb.org/t/p/w500/vZloFAK7NmvMGKE7VkF5UHaz0I.jpg',
          genres: ['Action', 'Thriller'],
          cast: ['Keanu Reeves', 'Donnie Yen', 'Bill Skarsgård'],
          synopsis: 'John Wick uncovers a path to defeating The High Table. But before he can earn his freedom, Wick must face off against a new enemy with powerful alliances across the globe.',
          duration: 169,
          director: 'Chad Stahelski',
        ),
        Movie(
          id: 2,
          title: 'THE BATMAN',
          year: 2022,
          rating: 7.8,
          poster: 'https://image.tmdb.org/t/p/w500/seyWFgGInaLqW7nOZvu0V95aOx8.jpg',
          genres: ['Action', 'Crime'],
          cast: ['Robert Pattinson', 'Zoë Kravitz', 'Paul Dano'],
          synopsis: 'When a sadistic serial killer begins murdering key political figures in Gotham, Batman is forced to investigate the city\'s hidden corruption.',
          duration: 176,
          director: 'Matt Reeves',
        ),
      ],
      'Adventure': [
        Movie(
          id: 3,
          title: 'AVATAR: THE WAY OF WATER',
          year: 2022,
          rating: 7.7,
          poster: 'https://image.tmdb.org/t/p/w500/94xxm5701CzOdJdUEdIuwqZaowx.jpg',
          genres: ['Adventure', 'Sci-Fi'],
          cast: ['Sam Worthington', 'Zoe Saldana', 'Sigourney Weaver'],
          synopsis: 'Jake Sully lives with his newfound family formed on the extrasolar moon Pandora.',
          duration: 192,
          director: 'James Cameron',
        ),
        Movie(
          id: 4,
          title: 'DUNE',
          year: 2021,
          rating: 8.0,
          poster: 'https://image.tmdb.org/t/p/w500/d5NXSklXo0qyIYkgV94XAgMIckC.jpg',
          genres: ['Adventure', 'Drama'],
          cast: ['Timothée Chalamet', 'Rebecca Ferguson', 'Oscar Isaac'],
          synopsis: 'A noble family becomes embroiled in a war for control over the galaxy\'s most valuable asset.',
          duration: 155,
          director: 'Denis Villeneuve',
        ),
      ],
      'Animation': [
        Movie(
          id: 5,
          title: 'SPIDER-MAN: ACROSS THE SPIDER-VERSE',
          year: 2023,
          rating: 8.6,
          poster: 'https://image.tmdb.org/t/p/w500/8Vt6mWEReuy4Of61Lnj5Xj704m8.jpg',
          genres: ['Animation', 'Action'],
          cast: ['Shameik Moore', 'Hailee Steinfeld', 'Oscar Isaac'],
          synopsis: 'Miles Morales catapults across the multiverse, where he encounters a team of Spider-People.',
          duration: 140,
          director: 'Joaquim Dos Santos',
        ),
        Movie(
          id: 6,
          title: 'THE SUPER MARIO BROS. MOVIE',
          year: 2023,
          rating: 7.7,
          poster: 'https://image.tmdb.org/t/p/w500/qNBAXBIQlnOThrVvA6mA2B5ggV6.jpg',
          genres: ['Animation', 'Adventure'],
          cast: ['Chris Pratt', 'Anya Taylor-Joy', 'Charlie Day'],
          synopsis: 'A plumber named Mario travels through an underground labyrinth with his brother.',
          duration: 92,
          director: 'Aaron Horvath',
        ),
      ],
    };

    setState(() {
      movies = fallbackMovies[category] ?? fallbackMovies['Action']!;
      isLoading = false;
      isError = false;
    });
  }

  // Navigation item builder
  Widget _buildNavItem(IconData icon, String label, int index) {
    final isSelected = _selectedNavIndex == index;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedNavIndex = index;
        });
        
        // Navigation logic
        if (index == 0) {
          // Home - navigate back to HomeScreen
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (context) => const HomeScreen()),
            (route) => false,
          );
        } else if (index == 1) {
          // Search
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const SearchScreen(),
            ),
          );
        } else if (index == 3) {
          // Profile
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const ProfilePage(),
            ),
          );
        }
      },
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            color: isSelected ? Colors.yellow : Colors.grey[600],
            size: 28,
          ),
          const SizedBox(height: 5),
          Text(
            label,
            style: TextStyle(
              color: isSelected ? Colors.yellow : Colors.grey[600],
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 20, left: 20, right: 20),
              child: SizedBox(
                height: 50,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: categories.length,
                  itemBuilder: (context, index) {
                    final category = categories[index];
                    final isSelected = selectedCategory == category;
                    
                    return Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: GestureDetector(
                        onTap: () {
                          setState(() {
                            selectedCategory = category;
                          });
                          _fetchMoviesByCategory(category);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected ? Colors.yellow : Colors.transparent,
                            borderRadius: BorderRadius.circular(25),
                            border: Border.all(
                              color: Colors.yellow,
                              width: 2,
                            ),
                          ),
                          child: Text(
                            category.toUpperCase(),
                            style: TextStyle(
                              color: isSelected ? Colors.black : Colors.yellow,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Movies Grid
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: isLoading
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: Colors.yellow,
                        ),
                      )
                    : isError
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.error_outline,
                                  color: Colors.yellow,
                                  size: 60,
                                ),
                                const SizedBox(height: 20),
                                Text(
                                  'Failed to load movies',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                  ),
                                ),
                                const SizedBox(height: 20),
                                ElevatedButton(
                                  onPressed: () => _fetchMoviesByCategory(selectedCategory),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.yellow,
                                  ),
                                  child: const Text(
                                    'Try Again',
                                    style: TextStyle(
                                      color: Colors.black,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          )
                        : movies.isEmpty
                            ? Center(
                                child: Text(
                                  'No movies found in $selectedCategory',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                  ),
                                ),
                              )
                            : GridView.builder(
                                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2,
                                  crossAxisSpacing: 15,
                                  mainAxisSpacing: 20,
                                  childAspectRatio: 0.6,
                                ),
                                itemCount: movies.length,
                                itemBuilder: (context, index) {
                                  final movie = movies[index];
                                  return _buildMovieCard(movie);
                                },
                              ),
              ),
            ),
          ],
        ),
      ),

      // Bottom Navigation Bar
      bottomNavigationBar: Container(
        height: 80,
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.95),
          border: Border(
            top: BorderSide(color: Colors.grey[800]!, width: 1),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildNavItem(Icons.home_filled, 'Home', 0),
            _buildNavItem(Icons.search, 'Search', 1),
            _buildNavItem(Icons.movie, 'Browse', 2),
            _buildNavItem(Icons.person, 'Profile', 3),
          ],
        ),
      ),
    );
  }

  Widget _buildMovieCard(Movie movie) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => MovieDetailsScreen(movie: movie),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.5),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Stack(
          children: [
            // Movie Poster
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                movie.poster,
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
            
            // Gradient Overlay
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.transparent,
                    Colors.black.withOpacity(0.6),
                    Colors.black.withOpacity(0.9),
                  ],
                ),
              ),
            ),
            
            // Movie Info at Bottom
            Positioned(
              bottom: 10,
              left: 10,
              right: 10,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Rating
                  Row(
                    children: [
                      Icon(
                        Icons.star,
                        color: Colors.yellow,
                        size: 16,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        movie.rating.toStringAsFixed(1),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  
                  const SizedBox(height: 5),
                  
                  // Movie Title
                  Text(
                    movie.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  
                  const SizedBox(height: 5),
                  
                  // Year
                  Text(
                    movie.year.toString(),
                    style: TextStyle(
                      color: Colors.grey[400],
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}