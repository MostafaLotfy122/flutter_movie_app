import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';
import 'movie_details_screen.dart';
import 'BrowseScreen.dart';
import 'SearchScreen.dart';
import 'profile_page.dart';  
import '../models/movie.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final PageController _featuredController = PageController();
  final ScrollController _scrollController = ScrollController();
  
  int _currentMovieIndex = 0;
  int _selectedNavIndex = 0;
  Timer? _autoSlideTimer;
  
  List<Movie> _featuredMovies = [];
  List<Movie> _actionMovies = [];
  List<Movie> _comedyMovies = [];
  List<Movie> _dramaMovies = [];
  List<Movie> _horrorMovies = [];
  bool _isLoading = true;
  String _error = '';
  
  bool _showAllActionMovies = false;
  bool _showAllComedyMovies = false;
  bool _showAllDramaMovies = false;
  bool _showAllHorrorMovies = false;

  @override
  void initState() {
    super.initState();
    _fetchAllMovies();
  }

  @override
  void dispose() {
    _autoSlideTimer?.cancel();
    _featuredController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  // Fetch all movies from YTS API
  Future<void> _fetchAllMovies() async {
    try {
      print('📡 Fetching movies from YTS API...');
      
      final proxyUrl = 'https://corsproxy.io/?';
      
      //  Fetch featured movies (top rated)
      final featuredUrl = 'https://yts.mx/api/v2/list_movies.json?limit=5&sort_by=rating';
      final featuredResponse = await http.get(
        Uri.parse('$proxyUrl${Uri.encodeComponent(featuredUrl)}'),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      );

      // Fetch movies by genre
      final genres = ['action', 'comedy', 'drama', 'horror'];
      final Map<String, List<Movie>> genreMovies = {};

      for (final genre in genres) {
        try {
          final genreUrl = 'https://yts.mx/api/v2/list_movies.json?genre=$genre&limit=15';
          final genreResponse = await http.get(
            Uri.parse('$proxyUrl${Uri.encodeComponent(genreUrl)}'),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
          );

          if (genreResponse.statusCode == 200) {
            final data = json.decode(genreResponse.body);
            final movies = data['data']['movies'] as List?;
            
            if (movies != null && movies.isNotEmpty) {
              genreMovies[genre] = movies.map((json) => Movie.fromJson(json)).toList();
            } else {
              genreMovies[genre] = _getFallbackMoviesForGenre(genre);
            }
          } else {
            genreMovies[genre] = _getFallbackMoviesForGenre(genre);
          }
        } catch (e) {
          genreMovies[genre] = _getFallbackMoviesForGenre(genre);
        }
      }

      if (featuredResponse.statusCode == 200) {
        final featuredData = json.decode(featuredResponse.body);
        final featuredList = featuredData['data']['movies'] as List?;
        
        setState(() {
          _featuredMovies = (featuredList ?? []).map((json) => Movie.fromJson(json)).toList();
          _actionMovies = genreMovies['action'] ?? [];
          _comedyMovies = genreMovies['comedy'] ?? [];
          _dramaMovies = genreMovies['drama'] ?? [];
          _horrorMovies = genreMovies['horror'] ?? [];
          _isLoading = false;
        });
        
        // Use fallback if API returns empty
        if (_featuredMovies.isEmpty) {
          _featuredMovies = _getFallbackFeaturedMovies();
        }
        
        // Add more fallback movies to trigger "See More" functionality
        if (_actionMovies.length <= 5) {
          _actionMovies.addAll(_getAdditionalFallbackMoviesForAction());
        }
        if (_comedyMovies.length <= 5) {
          _comedyMovies.addAll(_getAdditionalFallbackMoviesForComedy());
        }
        if (_dramaMovies.length <= 5) {
          _dramaMovies.addAll(_getAdditionalFallbackMoviesForDrama());
        }
        if (_horrorMovies.length <= 5) {
          _horrorMovies.addAll(_getAdditionalFallbackMoviesForHorror());
        }
        
        _startAutoSlide();
      } else {
        _useFallbackData();
      }
    } catch (e) {
      _useFallbackData();
    }
  }

  void _useFallbackData() {
    setState(() {
      _featuredMovies = _getFallbackFeaturedMovies();
      _actionMovies = _getFallbackMoviesForGenre('action');
      _comedyMovies = _getFallbackMoviesForGenre('comedy');
      _dramaMovies = _getFallbackMoviesForGenre('drama');
      _horrorMovies = _getFallbackMoviesForGenre('horror');
      
      // Add additional movies to show "See More" functionality
      _actionMovies.addAll(_getAdditionalFallbackMoviesForAction());
      _comedyMovies.addAll(_getAdditionalFallbackMoviesForComedy());
      _dramaMovies.addAll(_getAdditionalFallbackMoviesForDrama());
      _horrorMovies.addAll(_getAdditionalFallbackMoviesForHorror());
      
      _isLoading = false;
    });
    _startAutoSlide();
  }

  List<Movie> _getFallbackFeaturedMovies() {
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
    ];
  }

  List<Movie> _getFallbackMoviesForGenre(String genre) {
    switch (genre) {
      case 'action':
        return [
          Movie(
            id: 4,
            title: 'MAD MAX: FURY ROAD',
            year: 2015,
            rating: 8.1,
            poster: 'https://m.media-amazon.com/images/M/MV5BN2EwM2I5OWMtMGQyMi00Zjg1LWJkNTctZTdjYTA4OGUwZjMyXkEyXkFqcGdeQXVyMTMxODk2OTU@._V1_.jpg',
            genres: ['Action', 'Adventure'],
            cast: ['Tom Hardy', 'Charlize Theron', 'Nicholas Hoult'],
          ),
          Movie(
            id: 5,
            title: 'JOHN WICK',
            year: 2014,
            rating: 7.4,
            poster: 'https://m.media-amazon.com/images/M/MV5BMTU2NjA1ODgzMF5BMl5BanBnXkFtZTgwMTM2MTI4MjE@._V1_.jpg',
            genres: ['Action', 'Thriller'],
            cast: ['Keanu Reeves', 'Michael Nyqvist', 'Alfie Allen'],
          ),
          Movie(
            id: 6,
            title: 'THE MATRIX',
            year: 1999,
            rating: 8.7,
            poster: 'https://m.media-amazon.com/images/M/MV5BNzQzOTk3OTAtNDQ0Zi00ZTVkLWI0MTEtMDllZjNkYzNjNTc4L2ltYWdlXkEyXkFqcGdeQXVyNjU0OTQ0OTY@._V1_.jpg',
            genres: ['Action', 'Sci-Fi'],
            cast: ['Keanu Reeves', 'Laurence Fishburne', 'Carrie-Anne Moss'],
          ),
          Movie(
            id: 7,
            title: 'GLADIATOR',
            year: 2000,
            rating: 8.5,
            poster: 'https://m.media-amazon.com/images/M/MV5BMDliMmNhNDEtODUyOS00MjNlLTgxODEtN2U3NzIxMGVkZTA1L2ltYWdlXkEyXkFqcGdeQXVyNjU0OTQ0OTY@._V1_.jpg',
            genres: ['Action', 'Drama'],
            cast: ['Russell Crowe', 'Joaquin Phoenix', 'Connie Nielsen'],
          ),
          Movie(
            id: 8,
            title: '300',
            year: 2006,
            rating: 7.6,
            poster: 'https://m.media-amazon.com/images/M/MV5BMjAzNTkzNjcxNl5BMl5BanBnXkFtZTYwNDA4NjE3._V1_.jpg',
            genres: ['Action', 'Drama'],
            cast: ['Gerard Butler', 'Lena Headey', 'David Wenham'],
          ),
        ];
      
      case 'comedy':
        return [
          Movie(
            id: 101,
            title: 'SUPERBAD',
            year: 2007,
            rating: 7.6,
            poster: 'https://m.media-amazon.com/images/M/MV5BMTc0NjIyMjA2OF5BMl5BanBnXkFtZTcwMzIxNDE1MQ@@._V1_.jpg',
            genres: ['Comedy'],
            cast: ['Jonah Hill', 'Michael Cera', 'Christopher Mintz-Plasse'],
          ),
          Movie(
            id: 102,
            title: 'THE HANGOVER',
            year: 2009,
            rating: 7.7,
            poster: 'https://m.media-amazon.com/images/M/MV5BNGQwZjg5YmYtY2VkNC00NzliLTljYTctNzI5NmU3MjE2ODQzXkEyXkFqcGdeQXVyNzkwMjQ5NzM@._V1_.jpg',
            genres: ['Comedy'],
            cast: ['Bradley Cooper', 'Ed Helms', 'Zach Galifianakis'],
          ),
          Movie(
            id: 103,
            title: 'BRIDESMAIDS',
            year: 2011,
            rating: 6.8,
            poster: 'https://m.media-amazon.com/images/M/MV5BMjAyOTMyMzUxNl5BMl5BanBnXkFtZTcwODI4NDk2NA@@._V1_.jpg',
            genres: ['Comedy'],
            cast: ['Kristen Wiig', 'Maya Rudolph', 'Rose Byrne'],
          ),
          Movie(
            id: 104,
            title: 'STEP BROTHERS',
            year: 2008,
            rating: 6.9,
            poster: 'https://m.media-amazon.com/images/M/MV5BODViZDg3ZjgtNzBhMi00M2M1LWIzNmQtY2UwZWI1ZDQ2NWRjXkEyXkFqcGdeQXVyMTQxNzMzNDI@._V1_.jpg',
            genres: ['Comedy'],
            cast: ['Will Ferrell', 'John C. Reilly', 'Mary Steenburgen'],
          ),
          Movie(
            id: 105,
            title: 'ANCHORMAN',
            year: 2004,
            rating: 7.2,
            poster: 'https://m.media-amazon.com/images/M/MV5BMTQ2MzYwMzk5Ml5BMl5BanBnXkFtZTcwOTI4NzUyMw@@._V1_.jpg',
            genres: ['Comedy'],
            cast: ['Will Ferrell', 'Christina Applegate', 'Steve Carell'],
          ),
        ];
      
      case 'drama':
        return [
          Movie(
            id: 201,
            title: 'FORREST GUMP',
            year: 1994,
            rating: 8.8,
            poster: 'https://m.media-amazon.com/images/M/MV5BNWIwODRlZTUtY2U3ZS00Yzg1LWJhNzYtMmZiYmEyNmU1NjMzXkEyXkFqcGdeQXVyMTQxNzMzNDI@._V1_.jpg',
            genres: ['Drama'],
            cast: ['Tom Hanks', 'Robin Wright', 'Gary Sinise'],
          ),
          Movie(
            id: 202,
            title: 'THE GREEN MILE',
            year: 1999,
            rating: 8.6,
            poster: 'https://m.media-amazon.com/images/M/MV5BMTUxMzQyNjA5MF5BMl5BanBnXkFtZTYwOTU2NTY3._V1_.jpg',
            genres: ['Drama'],
            cast: ['Tom Hanks', 'Michael Clarke Duncan', 'David Morse'],
          ),
          Movie(
            id: 203,
            title: 'SCHINDLER\'S LIST',
            year: 1993,
            rating: 9.0,
            poster: 'https://m.media-amazon.com/images/M/MV5BNDE4OTMxMTctNmRhYy00NWE2LTg3YzItYTk3M2UwOTU5Njg4XkEyXkFqcGdeQXVyNjU0OTQ0OTY@._V1_.jpg',
            genres: ['Drama'],
            cast: ['Liam Neeson', 'Ben Kingsley', 'Ralph Fiennes'],
          ),
          Movie(
            id: 206,
            title: 'THE GODFATHER PART II',
            year: 1974,
            rating: 9.0,
            poster: 'https://m.media-amazon.com/images/M/MV5BMWMwMGQzZTItY2JlNC00OWZiLWIyMDctNDk2ZDQ2YjRjMWQ0XkEyXkFqcGdeQXVyNzkwMjQ5NzM@._V1_.jpg',
            genres: ['Drama', 'Crime'],
            cast: ['Al Pacino', 'Robert De Niro', 'Robert Duvall'],
          ),
          Movie(
            id: 207,
            title: 'THE DEPARTED',
            year: 2006,
            rating: 8.5,
            poster: 'https://m.media-amazon.com/images/M/MV5BMTI1MTY2OTIxNV5BMl5BanBnXkFtZTYwNjQ4NjY3._V1_.jpg',
            genres: ['Drama', 'Thriller'],
            cast: ['Leonardo DiCaprio', 'Matt Damon', 'Jack Nicholson'],
          ),
        ];
      
      case 'horror':
        return [
          Movie(
            id: 301,
            title: 'GET OUT',
            year: 2017,
            rating: 7.7,
            poster: 'https://m.media-amazon.com/images/M/MV5BMjUxMDQwNjcyNl5BMl5BanBnXkFtZTgwNzcwMzc0MTI@._V1_.jpg',
            genres: ['Horror'],
            cast: ['Daniel Kaluuya', 'Allison Williams', 'Bradley Whitford'],
          ),
          Movie(
            id: 302,
            title: 'A QUIET PLACE',
            year: 2018,
            rating: 7.5,
            poster: 'https://m.media-amazon.com/images/M/MV5BMjI0MDMzNTQ0M15BMl5BanBnXkFtZTgwMTM5NzM3NDM@._V1_.jpg',
            genres: ['Horror'],
            cast: ['Emily Blunt', 'John Krasinski', 'Millicent Simmonds'],
          ),
          Movie(
            id: 303,
            title: 'HEREDITARY',
            year: 2018,
            rating: 7.3,
            poster: 'https://m.media-amazon.com/images/M/MV5BOTU5MDg3OGItZWQ1Ny00ZGVmLTg2YTUtMzBkYzQ1YWIwZjlhXkEyXkFqcGdeQXVyNTAzMTY4MDA@._V1_.jpg',
            genres: ['Horror'],
            cast: ['Toni Collette', 'Milly Shapiro', 'Gabriel Byrne'],
          ),
          Movie(
            id: 306,
            title: 'THE SHINING',
            year: 1980,
            rating: 8.4,
            poster: 'https://m.media-amazon.com/images/M/MV5BZWFlYmY2MGEtZjVkYS00YzU4LTg0YjQtYzY1ZGE3NTA5NGQxXkEyXkFqcGdeQXVyMTQxNzMzNDI@._V1_.jpg',
            genres: ['Horror', 'Drama'],
            cast: ['Jack Nicholson', 'Shelley Duvall', 'Danny Lloyd'],
          ),
          Movie(
            id: 307,
            title: 'PSYCHO',
            year: 1960,
            rating: 8.5,
            poster: 'https://m.media-amazon.com/images/M/MV5BNTQwNDM1YzItNDAxZC00NWY2LTk0M2UtNDIwNWI5OGUyNWUxXkEyXkFqcGdeQXVyNzkwMjQ5NzM@._V1_.jpg',
            genres: ['Horror', 'Thriller'],
            cast: ['Anthony Perkins', 'Janet Leigh', 'Vera Miles'],
          ),
        ];
      
      default:
        return [];
    }
  }

  List<Movie> _getAdditionalFallbackMoviesForAction() {
    return [
      Movie(
        id: 10,
        title: 'AVENGERS: ENDGAME',
        year: 2019,
        rating: 8.4,
        poster: 'https://m.media-amazon.com/images/M/MV5BMTc5MDE2ODcwNV5BMl5BanBnXkFtZTgwMzI2NzQ2NzM@._V1_.jpg',
        genres: ['Action', 'Adventure'],
        cast: ['Robert Downey Jr.', 'Chris Evans', 'Mark Ruffalo'],
      ),
      Movie(
        id: 11,
        title: 'DIE HARD',
        year: 1988,
        rating: 8.2,
        poster: 'https://m.media-amazon.com/images/M/MV5BZjRlNDUxZjAtOGQ4OC00OTNlLTgxNmQtYTBmMDgwZmNmNjkxXkEyXkFqcGdeQXVyNzkwMjQ5NzM@._V1_.jpg',
        genres: ['Action', 'Thriller'],
        cast: ['Bruce Willis', 'Alan Rickman', 'Bonnie Bedelia'],
      ),
      Movie(
        id: 12,
        title: 'TERMINATOR 2: JUDGMENT DAY',
        year: 1991,
        rating: 8.6,
        poster: 'https://m.media-amazon.com/images/M/MV5BMGU2NzRmZjUtOGUxYS00ZjdjLWEwZWItY2NlM2JhNjkxNTFmXkEyXkFqcGdeQXVyNjU0OTQ0OTY@._V1_.jpg',
        genres: ['Action', 'Sci-Fi'],
        cast: ['Arnold Schwarzenegger', 'Linda Hamilton', 'Edward Furlong'],
      ),
      Movie(
        id: 13,
        title: 'THE DARK KNIGHT',
        year: 2008,
        rating: 9.0,
        poster: 'https://m.media-amazon.com/images/M/MV5BMTMxNTMwODM0NF5BMl5BanBnXkFtZTcwODAyMTk2Mw@@._V1_.jpg',
        genres: ['Action', 'Crime'],
        cast: ['Christian Bale', 'Heath Ledger', 'Aaron Eckhart'],
      ),
      Movie(
        id: 14,
        title: 'INCEPTION',
        year: 2010,
        rating: 8.8,
        poster: 'https://m.media-amazon.com/images/M/MV5BMjAxMzY3NjcxNF5BMl5BanBnXkFtZTcwNTI5OTM0Mw@@._V1_.jpg',
        genres: ['Action', 'Sci-Fi'],
        cast: ['Leonardo DiCaprio', 'Joseph Gordon-Levitt', 'Ellen Page'],
      ),
    ];
  }

  List<Movie> _getAdditionalFallbackMoviesForComedy() {
    return [
      Movie(
        id: 106,
        title: 'MEAN GIRLS',
        year: 2004,
        rating: 7.1,
        poster: 'https://m.media-amazon.com/images/M/MV5BMjE1MDQ4MjI1OV5BMl5BanBnXkFtZTcwNzcwODAzMw@@._V1_.jpg',
        genres: ['Comedy'],
        cast: ['Lindsay Lohan', 'Rachel McAdams', 'Tina Fey'],
      ),
      Movie(
        id: 107,
        title: '21 JUMP STREET',
        year: 2012,
        rating: 7.2,
        poster: 'https://m.media-amazon.com/images/M/MV5BNTZjNzRjMTMtZDMzNy00Y2ZjLTg0OTAtZjVhNzYyZmJjOTljXkEyXkFqcGdeQXVyODE5NzE3OTE@._V1_.jpg',
        genres: ['Comedy', 'Action'],
        cast: ['Jonah Hill', 'Channing Tatum', 'Ice Cube'],
      ),
    ];
  }

  List<Movie> _getAdditionalFallbackMoviesForDrama() {
    return [
      Movie(
        id: 204,
        title: 'THE PURSUIT OF HAPPYNESS',
        year: 2006,
        rating: 8.0,
        poster: 'https://m.media-amazon.com/images/M/MV5BMTQ5NjQ0NDI3NF5BMl5BanBnXkFtZTcwNDI0MjEzMw@@._V1_.jpg',
        genres: ['Drama'],
        cast: ['Will Smith', 'Jaden Smith', 'Thandie Newton'],
      ),
      Movie(
        id: 205,
        title: 'A BEAUTIFUL MIND',
        year: 2001,
        rating: 8.2,
        poster: 'https://m.media-amazon.com/images/M/MV5BMzcwYWFkYzktZjAzNC00OGY1LWI4YTgtNzc5MzVjMDVmNjY0XkEyXkFqcGdeQXVyMTQxNzMzNDI@._V1_.jpg',
        genres: ['Drama'],
        cast: ['Russell Crowe', 'Ed Harris', 'Jennifer Connelly'],
      ),
    ];
  }

  List<Movie> _getAdditionalFallbackMoviesForHorror() {
    return [
      Movie(
        id: 304,
        title: 'THE CONJURING',
        year: 2013,
        rating: 7.5,
        poster: 'https://m.media-amazon.com/images/M/MV5BMTM3NjA1NDMyMV5BMl5BanBnXkFtZTcwMDQzNDMzOQ@@._V1_.jpg',
        genres: ['Horror'],
        cast: ['Patrick Wilson', 'Vera Farmiga', 'Ron Livingston'],
      ),
      Movie(
        id: 305,
        title: 'IT',
        year: 2017,
        rating: 7.3,
        poster: 'https://m.media-amazon.com/images/M/MV5BZDVkZmI0YzAtNzdjYi00ZjhhLWE1ODEtMWMzMWMzNDA0NmQ4XkEyXkFqcGdeQXVyNzYzODM3Mzg@._V1_.jpg',
        genres: ['Horror'],
        cast: ['Bill Skarsgård', 'Jaeden Martell', 'Finn Wolfhard'],
      ),
    ];
  }

  void _startAutoSlide() {
    if (_featuredMovies.isEmpty) return;
    
    _autoSlideTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
      if (_featuredController.hasClients && _featuredMovies.length > 1) {
        final nextPage = (_currentMovieIndex + 1) % _featuredMovies.length;
        _featuredController.animateToPage(
          nextPage,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  String _formatCast(List<String> cast) {
    if (cast.isEmpty) return 'STARRING: NOT AVAILABLE';
    final topCast = cast.take(3).map((actor) => actor.toUpperCase()).toList();
    return topCast.join(' • ');
  }

  String _getRandomTopText() {
    final texts = [
      'HARLEY WAS SIT YOU FEEL',
      'EPIC CINEMA EXPERIENCE',
      'AWARD WINNING PERFORMANCE',
      'CRITICALLY ACCLAIMED',
      'MASTERPIECE OF STORYTELLING',
    ];
    return texts[_currentMovieIndex % texts.length];
  }

  // Build genre section widget with WORKING "See More"
  Widget _buildGenreSection({
    required String title,
    required List<Movie> movies,
    required bool showAll,
    required VoidCallback onToggle,
  }) {
    if (movies.isEmpty) return const SizedBox();
    
    // Show all movies if showAll is true, otherwise show only 5
    final displayMovies = showAll ? movies : movies.take(5).toList();
    
    return Container(
      padding: const EdgeInsets.only(bottom: 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with See More button ON THE SAME LINE
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Category Title
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                
                // See More button on the same line as title
                if (movies.length > 5)
                GestureDetector(
                  onTap: onToggle,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Row(
                      children: [
                        Text(
                          showAll ? 'SHOW LESS' : 'SEE MORE',
                          style: const TextStyle(
                            color: Colors.yellow,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          showAll ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_right,
                          color: Colors.yellow,
                          size: 20,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Movies Horizontal List
          SizedBox(
            height: 240,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              physics: const BouncingScrollPhysics(),
              itemCount: displayMovies.length,
              itemBuilder: (context, index) {
                final movie = displayMovies[index];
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
                    width: 140,
                    margin: EdgeInsets.only(
                      right: index < displayMovies.length - 1 ? 15 : 20,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Movie Poster
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            height: 180,
                            width: 140,
                            color: Colors.grey[900],
                            child: Image.network(
                              movie.poster.isNotEmpty
                                  ? movie.poster
                                  : 'https://via.placeholder.com/140x180/1a1a1a/FFFFFF?text=No+Poster',
                              fit: BoxFit.cover,
                              loadingBuilder: (context, child, loadingProgress) {
                                if (loadingProgress == null) return child;
                                return Center(
                                  child: CircularProgressIndicator(
                                    color: Colors.yellow,
                                  ),
                                );
                              },
                              errorBuilder: (context, error, stackTrace) {
                                return Container(
                                  color: Colors.grey[900],
                                  child: Center(
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.movie,
                                          color: Colors.grey[700],
                                          size: 40,
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          movie.title.split(' ').take(2).join(' '),
                                          style: const TextStyle(
                                            color: Colors.grey,
                                            fontSize: 12,
                                          ),
                                          textAlign: TextAlign.center,
                                          maxLines: 2,
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),

                        const SizedBox(height: 8),

                        // Movie Title
                        SizedBox(
                          width: 140,
                          child: Text(
                            movie.title,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),

                        const SizedBox(height: 4),

                        // Rating
                        SizedBox(
                          width: 140,
                          child: Row(
                            children: [
                              const Icon(
                                Icons.star,
                                color: Colors.yellow,
                                size: 14,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                movie.rating.toStringAsFixed(1),
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 13,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                '(${movie.year})',
                                style: TextStyle(
                                  color: Colors.grey[500],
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
              },
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(
                color: Colors.yellow,
                strokeWidth: 3,
              ),
              const SizedBox(height: 20),
              const Text(
                'Loading Movies...',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final currentMovie = _featuredMovies.isNotEmpty 
      ? _featuredMovies[_currentMovieIndex] 
      : _getFallbackFeaturedMovies().first;

    return Scaffold(
      backgroundColor: Colors.black,
      body: SingleChildScrollView(
        controller: _scrollController,
        child: Column(
          children: [
            // 🔝 TOP SECTION: Featured Movies
            SizedBox(
              height: MediaQuery.of(context).size.height,
              child: Stack(
                children: [
                  // Background Image
                  Container(
                    decoration: BoxDecoration(
                      image: DecorationImage(
                        image: NetworkImage(currentMovie.poster.isNotEmpty 
                          ? currentMovie.poster 
                          : 'https://via.placeholder.com/300x450/1a1a1a/FFFFFF?text=No+Poster'
                        ),
                        fit: BoxFit.cover,
                        colorFilter: ColorFilter.mode(
                          Colors.black.withOpacity(0.6),
                          BlendMode.darken,
                        ),
                      ),
                    ),
                  ),

                  // Content
                  Padding(
                    padding: EdgeInsets.only(
                      top: MediaQuery.of(context).padding.top + 40,
                      bottom: 80,
                    ),
                    child: Column(
                      children: [
                        // "Available Now" Image
                        Container(
                          height: 93,
                          child: Image.asset(
                            'assets/images/availablenow.png',
                            fit: BoxFit.contain,
                          ),
                        ),

                        const SizedBox(height: 10), // Reduced from 20

                        // MOVIE POSTER CAROUSEL - MOVED UP
                        SizedBox(
                          width: 234,
                          height: 351,
                          child: PageView.builder(
                            controller: _featuredController,
                            onPageChanged: (index) {
                              setState(() {
                                _currentMovieIndex = index;
                              });
                            },
                            itemCount: _featuredMovies.length,
                            itemBuilder: (context, index) {
                              final movie = _featuredMovies[index];
                              return GestureDetector(
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => MovieDetailsScreen(movie: movie),
                                    ),
                                  );
                                },
                                child: Stack(
                                  alignment: Alignment.topLeft,
                                  children: [
                                    // Movie poster
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(10),
                                      child: Image.network(
                                        movie.poster.isNotEmpty 
                                          ? movie.poster 
                                          : 'https://via.placeholder.com/234x351/1a1a1a/FFFFFF?text=No+Image',
                                        width: 234,
                                        height: 351,
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                    
                                    // Rating badge
                                    Positioned(
                                      top: 10,
                                      left: 10,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.black.withOpacity(0.8),
                                          borderRadius: BorderRadius.circular(15),
                                        ),
                                        child: Row(
                                          children: [
                                            const Icon(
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
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),

                        const SizedBox(height: 20), 

                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Column(
                            children: [
                              if (_featuredMovies.length > 1)
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: List.generate(_featuredMovies.length, (index) {
                                  return Container(
                                    width: _currentMovieIndex == index ? 16 : 6,
                                    height: 6,
                                    margin: const EdgeInsets.symmetric(horizontal: 4),
                                    decoration: BoxDecoration(
                                      color: _currentMovieIndex == index
                                          ? Colors.yellow
                                          : Colors.white.withOpacity(0.5),
                                      borderRadius: BorderRadius.circular(3),
                                    ),
                                  );
                                }),
                              ),

                              const SizedBox(height: 1), 

                              Container(
                                height: 146,
                                child: Image.asset(
                                  'assets/images/watchnow.png',
                                  fit: BoxFit.contain,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            Container(
              color: Colors.black,
              padding: const EdgeInsets.only(top: 20, bottom: 100), 
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildGenreSection(
                    title: 'Action',
                    movies: _actionMovies,
                    showAll: _showAllActionMovies,
                    onToggle: () {
                      setState(() {
                        _showAllActionMovies = !_showAllActionMovies;
                      });
                    },
                  ),

                  _buildGenreSection(
                    title: 'Comedy',
                    movies: _comedyMovies,
                    showAll: _showAllComedyMovies,
                    onToggle: () {
                      setState(() {
                        _showAllComedyMovies = !_showAllComedyMovies;
                      });
                    },
                  ),

                  // Drama Movies Section with WORKING "See More"
                  _buildGenreSection(
                    title: 'Drama',
                    movies: _dramaMovies,
                    showAll: _showAllDramaMovies,
                    onToggle: () {
                      setState(() {
                        _showAllDramaMovies = !_showAllDramaMovies;
                      });
                    },
                  ),

                  _buildGenreSection(
                    title: 'Horror',
                    movies: _horrorMovies,
                    showAll: _showAllHorrorMovies,
                    onToggle: () {
                      setState(() {
                        _showAllHorrorMovies = !_showAllHorrorMovies;
                      });
                    },
                  ),
                ],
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

Widget _buildNavItem(IconData icon, String label, int index) {
  final isSelected = _selectedNavIndex == index;
  return GestureDetector(
    onTap: () {
      setState(() {
        _selectedNavIndex = index;
      });
      
      if (index == 1) { // Search tab
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const SearchScreen(),
          ),
        );
      } else if (index == 2) { // Browse tab
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const BrowseScreen(),
          ),
        );
      } else if (index == 3) { // Profile tab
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
}