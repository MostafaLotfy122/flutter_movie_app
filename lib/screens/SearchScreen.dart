import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'movie_details_screen.dart';
import 'BrowseScreen.dart';
import 'home_screen.dart';
import 'profile_page.dart';  
import '../models/movie.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final int _selectedNavIndex = 1; 
  final TextEditingController _searchController = TextEditingController();
  List<Movie> _allMovies = [];
  List<Movie> _searchResults = [];
  bool _isLoading = true;
  bool _isSearching = false;
  bool _hasSearched = false;
  final String _error = '';

  @override
  void initState() {
    super.initState();
    _fetchAllMovies();
  }

  // Fetch all movies from YTS API
  Future<void> _fetchAllMovies() async {
    try {
      print('📡 Fetching all movies from YTS API for search...');
      
      // Use CORS proxy for web compatibility
      final proxyUrl = 'https://corsproxy.io/?';
      
      // Fetch movies with pagination to get more movies
      final List<Movie> allMovies = [];
      int page = 1;
      const int moviesPerPage = 50;
      const int maxPages = 5; 
      
      for (page = 1; page <= maxPages; page++) {
        final url = 'https://yts.mx/api/v2/list_movies.json?limit=$moviesPerPage&page=$page&sort_by=download_count';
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
            final pageMovies = movies.map((json) => Movie.fromJson(json)).toList();
            allMovies.addAll(pageMovies);
            print(' Fetched ${pageMovies.length} movies from page $page');
          }
          
          final movieCount = data['data']['movie_count'] as int? ?? 0;
          final currentCount = allMovies.length;
          if (currentCount >= movieCount || currentCount >= moviesPerPage * maxPages) {
            break;
          }
        } else {
          print(' Failed to fetch page $page: ${response.statusCode}');
          break;
        }
        
        // Small delay between requests
        await Future.delayed(const Duration(milliseconds: 200));
      }

      setState(() {
        _allMovies = allMovies;
        _isLoading = false;
      });
      
      print(' Total movies loaded: ${_allMovies.length}');
      
      // If API returns empty, use fallback
      if (_allMovies.isEmpty) {
        _useFallbackMovies();
      }
    } catch (e) {
      print(' Error fetching movies: $e');
      _useFallbackMovies();
    }
  }

  void _useFallbackMovies() {
    setState(() {
      _allMovies = _getFallbackMovies();
      _isLoading = false;
    });
  }

  List<Movie> _getFallbackMovies() {
    return [
      Movie(
        id: 1,
        title: 'THE SHAWSHANK REDEMPTION',
        year: 1994,
        rating: 9.3,
        poster: 'https://m.media-amazon.com/images/M/MV5BNDE3ODcxYzMtY2YzZC00NmNlLWJiNDMtZDViZWM2MzIxZDYwXkEyXkFqcGdeQXVyNjAwNDUxODI@._V1_.jpg',
        genres: ['Drama'],
        cast: ['Tim Robbins', 'Morgan Freeman', 'Bob Gunton'],
      ),
      Movie(
        id: 2,
        title: 'THE GODFATHER',
        year: 1972,
        rating: 9.2,
        poster: 'https://m.media-amazon.com/images/M/MV5BM2MyNjYxNmUtYTAwNi00MTYxLWJmNWYtYzZlODY3ZTk3OTFlXkEyXkFqcGdeQXVyNzkwMjQ5NzM@._V1_.jpg',
        genres: ['Crime', 'Drama'],
        cast: ['Marlon Brando', 'Al Pacino', 'James Caan'],
      ),
      Movie(
        id: 3,
        title: 'THE DARK KNIGHT',
        year: 2008,
        rating: 9.0,
        poster: 'https://m.media-amazon.com/images/M/MV5BMTMxNTMwODM0NF5BMl5BanBnXkFtZTcwODAyMTk2Mw@@._V1_.jpg',
        genres: ['Action', 'Crime', 'Drama'],
        cast: ['Christian Bale', 'Heath Ledger', 'Aaron Eckhart'],
      ),
      Movie(
        id: 4,
        title: 'PULP FICTION',
        year: 1994,
        rating: 8.9,
        poster: 'https://m.media-amazon.com/images/M/MV5BNGNhMDIzZTUtNTBlZi00MTRlLWFjM2ItYzViMjE3YzI5MjljXkEyXkFqcGdeQXVyNzkwMjQ5NzM@._V1_.jpg',
        genres: ['Crime', 'Drama'],
        cast: ['John Travolta', 'Uma Thurman', 'Samuel L. Jackson'],
      ),
      Movie(
        id: 5,
        title: 'INCEPTION',
        year: 2010,
        rating: 8.8,
        poster: 'https://m.media-amazon.com/images/M/MV5BMjAxMzY3NjcxNF5BMl5BanBnXkFtZTcwNTI5OTM0Mw@@._V1_.jpg',
        genres: ['Action', 'Sci-Fi', 'Thriller'],
        cast: ['Leonardo DiCaprio', 'Joseph Gordon-Levitt', 'Ellen Page'],
      ),
      Movie(
        id: 6,
        title: 'FORREST GUMP',
        year: 1994,
        rating: 8.8,
        poster: 'https://m.media-amazon.com/images/M/MV5BNWIwODRlZTUtY2U3ZS00Yzg1LWJhNzYtMmZiYmEyNmU1NjMzXkEyXkFqcGdeQXVyMTQxNzMzNDI@._V1_.jpg',
        genres: ['Drama', 'Romance'],
        cast: ['Tom Hanks', 'Robin Wright', 'Gary Sinise'],
      ),
      Movie(
        id: 7,
        title: 'THE MATRIX',
        year: 1999,
        rating: 8.7,
        poster: 'https://m.media-amazon.com/images/M/MV5BNzQzOTk3OTAtNDQ0Zi00ZTVkLWI0MTEtMDllZjNkYzNjNTc4L2ltYWdlXkEyXkFqcGdeQXVyNjU0OTQ0OTY@._V1_.jpg',
        genres: ['Action', 'Sci-Fi'],
        cast: ['Keanu Reeves', 'Laurence Fishburne', 'Carrie-Anne Moss'],
      ),
      Movie(
        id: 8,
        title: 'GLADIATOR',
        year: 2000,
        rating: 8.5,
        poster: 'https://m.media-amazon.com/images/M/MV5BMDliMmNhNDEtODUyOS00MjNlLTgxODEtN2U3NzIxMGVkZTA1L2ltYWdlXkEyXkFqcGdeQXVyNjU0OTQ0OTY@._V1_.jpg',
        genres: ['Action', 'Adventure', 'Drama'],
        cast: ['Russell Crowe', 'Joaquin Phoenix', 'Connie Nielsen'],
      ),
      Movie(
        id: 9,
        title: 'AVENGERS: ENDGAME',
        year: 2019,
        rating: 8.4,
        poster: 'https://m.media-amazon.com/images/M/MV5BMTc5MDE2ODcwNV5BMl5BanBnXkFtZTgwMzI2NzQ2NzM@._V1_.jpg',
        genres: ['Action', 'Adventure', 'Drama'],
        cast: ['Robert Downey Jr.', 'Chris Evans', 'Mark Ruffalo'],
      ),
      Movie(
        id: 10,
        title: 'INTERSTELLAR',
        year: 2014,
        rating: 8.6,
        poster: 'https://m.media-amazon.com/images/M/MV5BZjdkOTU3MDktN2IxOS00OGEyLWFmMjktY2FiMmZkNWIyODZiXkEyXkFqcGdeQXVyMTMxODk2OTU@._V1_.jpg',
        genres: ['Adventure', 'Drama', 'Sci-Fi'],
        cast: ['Matthew McConaughey', 'Anne Hathaway', 'Jessica Chastain'],
      ),
      Movie(
        id: 11,
        title: 'JOHN WICK',
        year: 2014,
        rating: 7.4,
        poster: 'https://m.media-amazon.com/images/M/MV5BMTU2NjA1ODgzMF5BMl5BanBnXkFtZTgwMTM2MTI4MjE@._V1_.jpg',
        genres: ['Action', 'Thriller'],
        cast: ['Keanu Reeves', 'Michael Nyqvist', 'Alfie Allen'],
      ),
      Movie(
        id: 12,
        title: 'MAD MAX: FURY ROAD',
        year: 2015,
        rating: 8.1,
        poster: 'https://m.media-amazon.com/images/M/MV5BN2EwM2I5OWMtMGQyMi00Zjg1LWJkNTctZTdjYTA4OGUwZjMyXkEyXkFqcGdeQXVyMTMxODk2OTU@._V1_.jpg',
        genres: ['Action', 'Adventure'],
        cast: ['Tom Hardy', 'Charlize Theron', 'Nicholas Hoult'],
      ),
      Movie(
        id: 13,
        title: 'THE CONJURING',
        year: 2013,
        rating: 7.5,
        poster: 'https://m.media-amazon.com/images/M/MV5BMTM3NjA1NDMyMV5BMl5BanBnXkFtZTcwMDQzNDMzOQ@@._V1_.jpg',
        genres: ['Horror', 'Mystery', 'Thriller'],
        cast: ['Patrick Wilson', 'Vera Farmiga', 'Ron Livingston'],
      ),
      Movie(
        id: 14,
        title: 'GET OUT',
        year: 2017,
        rating: 7.7,
        poster: 'https://m.media-amazon.com/images/M/MV5BMjUxMDQwNjcyNl5BMl5BanBnXkFtZTgwNzcwMzc0MTI@._V1_.jpg',
        genres: ['Horror', 'Mystery', 'Thriller'],
        cast: ['Daniel Kaluuya', 'Allison Williams', 'Bradley Whitford'],
      ),
      Movie(
        id: 15,
        title: 'SUPERBAD',
        year: 2007,
        rating: 7.6,
        poster: 'https://m.media-amazon.com/images/M/MV5BMTc0NjIyMjA2OF5BMl5BanBnXkFtZTcwMzIxNDE1MQ@@._V1_.jpg',
        genres: ['Comedy'],
        cast: ['Jonah Hill', 'Michael Cera', 'Christopher Mintz-Plasse'],
      ),
      Movie(
        id: 16,
        title: 'THE LORD OF THE RINGS: THE RETURN OF THE KING',
        year: 2003,
        rating: 9.0,
        poster: 'https://m.media-amazon.com/images/M/MV5BNzA5ZDNlZWMtM2NhNS00NDJjLTk4NDItYTRmY2EwMWZlMTY3XkEyXkFqcGdeQXVyNzkwMjQ5NzM@._V1_.jpg',
        genres: ['Action', 'Adventure', 'Drama'],
        cast: ['Elijah Wood', 'Viggo Mortensen', 'Ian McKellen'],
      ),
      Movie(
        id: 17,
        title: 'FIGHT CLUB',
        year: 1999,
        rating: 8.8,
        poster: 'https://m.media-amazon.com/images/M/MV5BNDIzNDU0YzEtYzE5Ni00ZjlkLTk5ZjgtNjM3NWE4YzA3Nzk3XkEyXkFqcGdeQXVyMjUzOTY1NTc@._V1_.jpg',
        genres: ['Drama'],
        cast: ['Brad Pitt', 'Edward Norton', 'Helena Bonham Carter'],
      ),
      Movie(
        id: 18,
        title: 'STAR WARS: EPISODE V - THE EMPIRE STRIKES BACK',
        year: 1980,
        rating: 8.7,
        poster: 'https://m.media-amazon.com/images/M/MV5BYmU1NDRjNDgtMzhiMi00NjZmLTg5NGItZDNiZjU5NTU4OTE0XkEyXkFqcGdeQXVyNzkwMjQ5NzM@._V1_.jpg',
        genres: ['Action', 'Adventure', 'Fantasy'],
        cast: ['Mark Hamill', 'Harrison Ford', 'Carrie Fisher'],
      ),
      Movie(
        id: 19,
        title: 'THE LORD OF THE RINGS: THE FELLOWSHIP OF THE RING',
        year: 2001,
        rating: 8.8,
        poster: 'https://m.media-amazon.com/images/M/MV5BN2EyZjM3NzUtNWUzMi00MTgxLWI0NTctMzY4M2VlOTdjZWRiXkEyXkFqcGdeQXVyNDUzOTQ5MjY@._V1_.jpg',
        genres: ['Action', 'Adventure', 'Drama'],
        cast: ['Elijah Wood', 'Ian McKellen', 'Orlando Bloom'],
      ),
      Movie(
        id: 20,
        title: 'GOODFELLAS',
        year: 1990,
        rating: 8.7,
        poster: 'https://m.media-amazon.com/images/M/MV5BY2NkZjEzMDgtN2RjYy00YzM1LWI4ZmQtMjIwYjFjNmI3ZGEwXkEyXkFqcGdeQXVyNzkwMjQ5NzM@._V1_.jpg',
        genres: ['Biography', 'Crime', 'Drama'],
        cast: ['Robert De Niro', 'Ray Liotta', 'Joe Pesci'],
      ),
    ];
  }

  void _performSearch(String query) {
    if (query.isEmpty) {
      setState(() {
        _searchResults = [];
        _hasSearched = false;
        _isSearching = false;
      });
      return;
    }

    setState(() {
      _isSearching = true;
    });

    // Simulate API delay
    Future.delayed(const Duration(milliseconds: 200), () {
      final results = _allMovies.where((movie) {
        final title = movie.title.toLowerCase();
        final searchQuery = query.toLowerCase();
        
        // Search in title
        return title.contains(searchQuery);
      }).toList();

      setState(() {
        _searchResults = results;
        _hasSearched = true;
        _isSearching = false;
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Container(
          height: 50,
          decoration: BoxDecoration(
            color: Colors.grey[900],
            borderRadius: BorderRadius.circular(25),
          ),
          child: Row(
            children: [
              const SizedBox(width: 15),
              Icon(
                Icons.search,
                color: Colors.grey[400],
                size: 24,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _searchController,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                  ),
                  decoration: const InputDecoration(
                    hintText: 'Search',
                    hintStyle: TextStyle(
                      color: Colors.grey,
                      fontSize: 16,
                    ),
                    border: InputBorder.none,
                  ),
                  onChanged: _performSearch,
                  onSubmitted: _performSearch,
                ),
              ),
              if (_searchController.text.isNotEmpty)
                IconButton(
                  icon: Icon(
                    Icons.close,
                    color: Colors.grey[400],
                  ),
                  onPressed: () {
                    _searchController.clear();
                    _performSearch('');
                  },
                ),
              const SizedBox(width: 10),
            ],
          ),
        ),
      ),
      body: _buildBody(),
      bottomNavigationBar: _buildBottomNavigationBar(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(
              color: Colors.yellow,
              strokeWidth: 3,
            ),
            const SizedBox(height: 20),
            const Text(
              'Loading movies...',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      );
    }

    if (_isSearching) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(
              color: Colors.yellow,
              strokeWidth: 3,
            ),
            const SizedBox(height: 20),
            const Text(
              'Searching...',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      );
    }

    if (_searchController.text.isEmpty && !_hasSearched) {
      return Center(
        child: Container(
          width: 150, // Width of the image: 300 pixels
          height: 150, // Height of the image: 300 pixels
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Image.asset(
            'assets/images/search.png',
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) {
              return Container(
                decoration: BoxDecoration(
                  color: Colors.grey[900],
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Center(
                  child: Icon(
                    Icons.search,
                    color: Colors.yellow,
                    size: 80,
                  ),
                ),
              );
            },
          ),
        ),
      );
    }

    if (_searchResults.isEmpty && _hasSearched) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.search_off,
              color: Colors.grey,
              size: 80,
            ),
            const SizedBox(height: 20),
            Text(
              'No results found for "${_searchController.text}"',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    // Grid layout with 2 columns - ONLY IMAGE AND RATING
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2, // 2 columns
        crossAxisSpacing: 16, // Space between columns
        mainAxisSpacing: 16, // Space between rows
        childAspectRatio: 0.7, // Ratio for movie posters
      ),
      itemCount: _searchResults.length,
      itemBuilder: (context, index) {
        final movie = _searchResults[index];
        return _buildMovieGridItem(movie);
      },
    );
  }

  Widget _buildMovieGridItem(Movie movie) {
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
              color: Colors.black.withOpacity(0.3),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Stack(
            children: [
              // Movie Poster - Takes full container
              Container(
                width: double.infinity,
                height: double.infinity,
                color: Colors.grey[900],
                child: Image.network(
                  movie.poster.isNotEmpty
                      ? movie.poster
                      : 'https://via.placeholder.com/300x450/1a1a1a/FFFFFF?text=No+Poster',
                  fit: BoxFit.cover,
                  width: double.infinity,
                  height: double.infinity,
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return Center(
                      child: CircularProgressIndicator(
                        color: Colors.yellow,
                        strokeWidth: 2,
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
              
              // Rating Badge - Positioned at top left
              Positioned(
                top: 12,
                left: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.7),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.star,
                        color: Colors.yellow,
                        size: 16,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        movie.rating.toStringAsFixed(1),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomNavigationBar() {
    return Container(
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
          _buildNavItem(Icons.home_filled, 'Home', 0, const HomeScreen()),
          _buildNavItem(Icons.search, 'Search', 1, const SearchScreen()),
          _buildNavItem(Icons.movie, 'Browse', 2, const BrowseScreen()),
          _buildNavItem(Icons.person, 'Profile', 3, const ProfilePage()),  
        ],
      ),
    );
  }

  Widget _buildNavItem(IconData icon, String label, int index, Widget screen) {
    final isSelected = _selectedNavIndex == index;
    return GestureDetector(
      onTap: () {
        if (index != _selectedNavIndex) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => screen,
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
}