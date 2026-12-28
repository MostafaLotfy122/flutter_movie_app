import '../config.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http; // package to call APIs
import 'dart:convert'; // Used to convert JSON response to Dart objects
import '../models/movie.dart';
import 'movie_details_screen.dart';
import 'home_screen.dart';
import 'SearchScreen.dart';
import 'profile_page.dart';  

// Browse Screen Widget
class BrowseScreen extends StatefulWidget {
  const BrowseScreen({super.key});

  @override
  State<BrowseScreen> createState() => _BrowseScreenState();
}

class _BrowseScreenState extends State<BrowseScreen> {
  // List of available movie categories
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
  
  String selectedCategory = 'Action'; // Currently selected category
  List<Movie> movies = []; // Movies loaded from API
  bool isLoading = true; // Loading state while fetching movies
  bool isError = false; // Error if API fails
  int _selectedNavIndex = 2; // Selected item in bottom navigation bar

  @override
  void initState() {
    super.initState();
     // Load Action movies when screen opens
    _fetchMoviesByCategory(selectedCategory);
  }

  // Fetch movies based on selected category
  Future<void> _fetchMoviesByCategory(String category) async {
    setState(() {// Show loading spinner
      isLoading = true;
      isError = false;
    });

    try {//Cross-Origin Resource Sharing (CORS) 
    //Access to fetch has been blocked by CORS policy
      final proxyUrl = 'https://corsproxy.io/?'; //corsproxy dah ben el app wa el apis 3asahn yeb2a ashal
      
      // YTS API endpoint for selected genre
      final ytsUrl = 'https://yts.mx/api/v2/list_movies.json?genre=$category&limit=20';
      final response = await http.get( //yatlob el bayanat men api wa yestana le7ad ma el server yarod 
      // response yefdal me5azen el el rad men el api
        Uri.parse('$proxyUrl${Uri.encodeComponent(ytsUrl)}'),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) { // Check if request succeeded
        final data = json.decode(response.body); // Convert JSON response into Dart Map
        final moviesData = data['data']['movies'] as List?; // Extract movies list from API response
        
        // If movies exist
        if (moviesData != null && moviesData.isNotEmpty) {
          final fetchedMovies = <Movie>[]; // Temporary list to store parsed movies
          
          // Loop through all movies returned by API
          for (var movie in moviesData) {
            // Convert JSON movie into Movie object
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
              cast: _extractCastFromJson(movie), // Extract cast names
              synopsis: movie['synopsis'] ?? 'No description available.',
              duration: movie['runtime'] ?? 120,
              director: '', 
            ));
          }
          
          // Update UI with fetched movies
          setState(() {
            movies = fetchedMovies;
            isLoading = false;
          });
          return;
        }
      }
      
      // If YTS fails, try TMDB API
      await _fetchMoviesFromTMDB(category);
      
    } catch (e) {
      print('Error fetching movies from YTS: $e');
      await _fetchMoviesFromTMDB(category);// Try backup API
    }
  }

  // Extract cast names from YTS JSON
  List<String> _extractCastFromJson(Map<String, dynamic> movieJson) {
    try {
      final cast = movieJson['cast'] as List?; // Get cast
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

// fatch aw baynady 3al movies from TMDB if YTS fails
  Future<void> _fetchMoviesFromTMDB(String category) async {
    try {
      final proxyUrl = 'https://corsproxy.io/?';
      // Convert category name into TMDB genre id
      final genreId = _getTMDBGenreId(category);
      
      final url = 'https://api.themoviedb.org/3/discover/movie?api_key=$tmdbApiKey&with_genres=$genreId&sort_by=popularity.desc&page=1';
      
      // Send request
      final response = await http.get(
        Uri.parse('$proxyUrl${Uri.encodeComponent(url)}'),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      );

       // If success
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        // Extract results array
        final results = data['results'] as List?;
        
        if (results != null && results.isNotEmpty) {
          final fetchedMovies = <Movie>[];
          
          // Convert each movie JSON into Movie object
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
          
          // Refresh UI
          setState(() {
            movies = fetchedMovies;
            isLoading = false;
          });
          return;
        }
      }
      
      // If no data returned, use local fallback movies
      _showFallbackMovies(category);
      
    } catch (e) {
      print('Error fetching movies from TMDB: $e');
      _showFallbackMovies(category);
    }
  }

  // Convert category name into TMDB genre ID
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
    
    return genreMap[category] ?? 28;
  }
 // law el api fashal aw el internet fasal ye3red ay movies met8azena badal ma teb2a fadya
  void _showFallbackMovies(String category) {
    final allFallbackMovies = _getAllFallbackMovies();
    
    setState(() {
      movies = allFallbackMovies[category] ?? allFallbackMovies['Action']!;
      isLoading = false;
      isError = false;
    });
  }

// locally stored 3ashan law fy ay moshkela fy el api yezhar el data ely ana meda5lha badal ma teb2a fadya 
  Map<String, List<Movie>> _getAllFallbackMovies() {
    return {
      'Action': [
        Movie(
          id: 4,
          title: 'MAD MAX: FURY ROAD',
          year: 2015,
          rating: 8.1,
          poster: 'https://m.media-amazon.com/images/M/MV5BN2EwM2I5OWMtMGQyMi00Zjg1LWJkNTctZTdjYTA4OGUwZjMyXkEyXkFqcGdeQXVyMTMxODk2OTU@._V1_.jpg',
          genres: ['Action', 'Adventure'],
          cast: ['Tom Hardy', 'Charlize Theron', 'Nicholas Hoult'],
          synopsis: 'In a post-apocalyptic wasteland, a woman rebels against a tyrannical ruler.',
          duration: 120,
          director: 'George Miller',
        ),
        Movie(
          id: 5,
          title: 'JOHN WICK',
          year: 2014,
          rating: 7.4,
          poster: 'https://m.media-amazon.com/images/M/MV5BMTU2NjA1ODgzMF5BMl5BanBnXkFtZTgwMTM2MTI4MjE@._V1_.jpg',
          genres: ['Action', 'Thriller'],
          cast: ['Keanu Reeves', 'Michael Nyqvist', 'Alfie Allen'],
          synopsis: 'An ex-hitman comes out of retirement.',
          duration: 101,
          director: 'Chad Stahelski',
        ),
        Movie(
          id: 6,
          title: 'THE MATRIX',
          year: 1999,
          rating: 8.7,
          poster: 'https://m.media-amazon.com/images/M/MV5BNzQzOTk3OTAtNDQ0Zi00ZTVkLWI0MTEtMDllZjNkYzNjNTc4L2ltYWdlXkEyXkFqcGdeQXVyNjU0OTQ0OTY@._V1_.jpg',
          genres: ['Action', 'Sci-Fi'],
          cast: ['Keanu Reeves', 'Laurence Fishburne', 'Carrie-Anne Moss'],
          synopsis: 'A computer hacker learns about the true nature of his reality.',
          duration: 136,
          director: 'Lana Wachowski',
        ),
        Movie(
          id: 7,
          title: 'GLADIATOR',
          year: 2000,
          rating: 8.5,
          poster: 'https://m.media-amazon.com/images/M/MV5BMDliMmNhNDEtODUyOS00MjNlLTgxODEtN2U3NzIxMGVkZTA1L2ltYWdlXkEyXkFqcGdeQXVyNjU0OTQ0OTY@._V1_.jpg',
          genres: ['Action', 'Drama'],
          cast: ['Russell Crowe', 'Joaquin Phoenix', 'Connie Nielsen'],
          synopsis: 'A former Roman General sets out to exact vengeance.',
          duration: 155,
          director: 'Ridley Scott',
        ),
        Movie(
          id: 13,
          title: 'THE DARK KNIGHT',
          year: 2008,
          rating: 9.0,
          poster: 'https://m.media-amazon.com/images/M/MV5BMTMxNTMwODM0NF5BMl5BanBnXkFtZTcwODAyMTk2Mw@@._V1_.jpg',
          genres: ['Action', 'Crime'],
          cast: ['Christian Bale', 'Heath Ledger', 'Aaron Eckhart'],
          synopsis: 'Batman faces the Joker.',
          duration: 152,
          director: 'Christopher Nolan',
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
          synopsis: 'Jake Sully lives with his newfound family on Pandora.',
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
          synopsis: 'A noble family becomes embroiled in a war for control.',
          duration: 155,
          director: 'Denis Villeneuve',
        ),
        Movie(
          id: 10,
          title: 'AVENGERS: ENDGAME',
          year: 2019,
          rating: 8.4,
          poster: 'https://m.media-amazon.com/images/M/MV5BMTc5MDE2ODcwNV5BMl5BanBnXkFtZTgwMzI2NzQ2NzM@._V1_.jpg',
          genres: ['Action', 'Adventure'],
          cast: ['Robert Downey Jr.', 'Chris Evans', 'Mark Ruffalo'],
          synopsis: 'The Avengers assemble to reverse Thanos\' actions.',
          duration: 181,
          director: 'Anthony Russo',
        ),
        Movie(
          id: 14,
          title: 'INCEPTION',
          year: 2010,
          rating: 8.8,
          poster: 'https://m.media-amazon.com/images/M/MV5BMjAxMzY3NjcxNF5BMl5BanBnXkFtZTcwNTI5OTM0Mw@@._V1_.jpg',
          genres: ['Action', 'Sci-Fi', 'Adventure'],
          cast: ['Leonardo DiCaprio', 'Joseph Gordon-Levitt', 'Ellen Page'],
          synopsis: 'A thief steals secrets through dream-sharing technology.',
          duration: 148,
          director: 'Christopher Nolan',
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
          synopsis: 'Miles Morales catapults across the multiverse.',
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
          synopsis: 'A plumber named Mario travels through an underground labyrinth.',
          duration: 92,
          director: 'Aaron Horvath',
        ),
      ],
      'Comedy': [
        Movie(
          id: 101,
          title: 'SUPERBAD',
          year: 2007,
          rating: 7.6,
          poster: 'https://m.media-amazon.com/images/M/MV5BMTc0NjIyMjA2OF5BMl5BanBnXkFtZTcwMzIxNDE1MQ@@._V1_.jpg',
          genres: ['Comedy'],
          cast: ['Jonah Hill', 'Michael Cera', 'Christopher Mintz-Plasse'],
          synopsis: 'Two high school seniors try to throw a party.',
          duration: 113,
          director: 'Greg Mottola',
        ),
        Movie(
          id: 102,
          title: 'THE HANGOVER',
          year: 2009,
          rating: 7.7,
          poster: 'https://m.media-amazon.com/images/M/MV5BNGQwZjg5YmYtY2VkNC00NzliLTljYTctNzI5NmU3MjE2ODQzXkEyXkFqcGdeQXVyNzkwMjQ5NzM@._V1_.jpg',
          genres: ['Comedy'],
          cast: ['Bradley Cooper', 'Ed Helms', 'Zach Galifianakis'],
          synopsis: 'Three friends try to find their missing bachelor.',
          duration: 100,
          director: 'Todd Phillips',
        ),
        Movie(
          id: 103,
          title: 'BRIDESMAIDS',
          year: 2011,
          rating: 6.8,
          poster: 'https://m.media-amazon.com/images/M/MV5BMjAyOTMyMzUxNl5BMl5BanBnXkFtZTcwODI4NDk2NA@@._V1_.jpg',
          genres: ['Comedy'],
          cast: ['Kristen Wiig', 'Maya Rudolph', 'Rose Byrne'],
          synopsis: 'Competition between maid of honor and a bridesmaid.',
          duration: 125,
          director: 'Paul Feig',
        ),
        Movie(
          id: 104,
          title: 'STEP BROTHERS',
          year: 2008,
          rating: 6.9,
          poster: 'https://m.media-amazon.com/images/M/MV5BODViZDg3ZjgtNzBhMi00M2M1LWIzNmQtY2UwZWI1ZDQ2NWRjXkEyXkFqcGdeQXVyMTQxNzMzNDI@._V1_.jpg',
          genres: ['Comedy'],
          cast: ['Will Ferrell', 'John C. Reilly', 'Mary Steenburgen'],
          synopsis: 'Two middle-aged losers become roommates.',
          duration: 98,
          director: 'Adam McKay',
        ),
      ],
      'Crime': [
        Movie(
          id: 2,
          title: 'THE GODFATHER',
          year: 1972,
          rating: 9.2,
          poster: 'https://m.media-amazon.com/images/M/MV5BM2MyNjYxNmUtYTAwNi00MTYxLWJmNWYtYzZlODY3ZTk3OTFlXkEyXkFqcGdeQXVyNzkwMjQ5NzM@._V1_.jpg',
          genres: ['Crime', 'Drama'],
          cast: ['Marlon Brando', 'Al Pacino', 'James Caan'],
          synopsis: 'The aging patriarch of an organized crime dynasty.',
          duration: 175,
          director: 'Francis Ford Coppola',
        ),
        Movie(
          id: 13,
          title: 'THE DARK KNIGHT',
          year: 2008,
          rating: 9.0,
          poster: 'https://m.media-amazon.com/images/M/MV5BMTMxNTMwODM0NF5BMl5BanBnXkFtZTcwODAyMTk2Mw@@._V1_.jpg',
          genres: ['Action', 'Crime'],
          cast: ['Christian Bale', 'Heath Ledger', 'Aaron Eckhart'],
          synopsis: 'Batman faces the Joker.',
          duration: 152,
          director: 'Christopher Nolan',
        ),
        Movie(
          id: 207,
          title: 'THE DEPARTED',
          year: 2006,
          rating: 8.5,
          poster: 'https://m.media-amazon.com/images/M/MV5BMTI1MTY2OTIxNV5BMl5BanBnXkFtZTYwNjQ4NjY3._V1_.jpg',
          genres: ['Drama', 'Crime'],
          cast: ['Leonardo DiCaprio', 'Matt Damon', 'Jack Nicholson'],
          synopsis: 'An undercover cop and a mole race to identify each other.',
          duration: 151,
          director: 'Martin Scorsese',
        ),
      ],
      'Documentary': [
        Movie(
          id: 501,
          title: 'OUR PLANET',
          year: 2019,
          rating: 9.3,
          poster: 'https://m.media-amazon.com/images/M/MV5BZGNhMjUyZDAtN2I2MS00Y2M5LTkzNzUtYmE4ODI5ZTM0OTU5XkEyXkFqcGdeQXVyNjY1MTg4Mzc@._V1_.jpg',
          genres: ['Documentary'],
          cast: ['David Attenborough'],
          synopsis: 'Explores the rich natural wonders of the world.',
          duration: 60,
          director: 'Alastair Fothergill',
        ),
        Movie(
          id: 502,
          title: 'FREE SOLO',
          year: 2018,
          rating: 8.1,
          poster: 'https://m.media-amazon.com/images/M/MV5BOTUxMzU4MjctOTY3MS00MjA0LWE4YmMtZGI2OWU0NzY2NzhmXkEyXkFqcGdeQXVyNjY1MTg4Mzc@._V1_.jpg',
          genres: ['Documentary'],
          cast: ['Alex Honnold'],
          synopsis: 'Alex Honnold attempts to climb El Capitan without a rope.',
          duration: 100,
          director: 'Jimmy Chin',
        ),
      ],
      'Drama': [
        Movie(
          id: 1,
          title: 'THE SHAWSHANK REDEMPTION',
          year: 1994,
          rating: 9.3,
          poster: 'https://m.media-amazon.com/images/M/MV5BNDE3ODcxYzMtY2YzZC00NmNlLWJiNDMtZDViZWM2MzIxZDYwXkEyXkFqcGdeQXVyNjAwNDUxODI@._V1_.jpg',
          genres: ['Drama'],
          cast: ['Tim Robbins', 'Morgan Freeman', 'Bob Gunton'],
          synopsis: 'Two imprisoned men bond over many years.',
          duration: 142,
          director: 'Frank Darabont',
        ),
        Movie(
          id: 2,
          title: 'THE GODFATHER',
          year: 1972,
          rating: 9.2,
          poster: 'https://m.media-amazon.com/images/M/MV5BM2MyNjYxNmUtYTAwNi00MTYxLWJmNWYtYzZlODY3ZTk3OTFlXkEyXkFqcGdeQXVyNzkwMjQ5NzM@._V1_.jpg',
          genres: ['Crime', 'Drama'],
          cast: ['Marlon Brando', 'Al Pacino', 'James Caan'],
          synopsis: 'The aging patriarch of an organized crime dynasty.',
          duration: 175,
          director: 'Francis Ford Coppola',
        ),
        Movie(
          id: 201,
          title: 'FORREST GUMP',
          year: 1994,
          rating: 8.8,
          poster: 'https://m.media-amazon.com/images/M/MV5BNWIwODRlZTUtY2U3ZS00Yzg1LWJhNzYtMmZiYmEyNmU1NjMzXkEyXkFqcGdeQXVyMTQxNzMzNDI@._V1_.jpg',
          genres: ['Drama'],
          cast: ['Tom Hanks', 'Robin Wright', 'Gary Sinise'],
          synopsis: 'The history of the United States from the 1950s to the 70s.',
          duration: 142,
          director: 'Robert Zemeckis',
        ),
      ],
      'Family': [
        Movie(
          id: 6,
          title: 'THE SUPER MARIO BROS. MOVIE',
          year: 2023,
          rating: 7.7,
          poster: 'https://image.tmdb.org/t/p/w500/qNBAXBIQlnOThrVvA6mA2B5ggV6.jpg',
          genres: ['Animation', 'Family'],
          cast: ['Chris Pratt', 'Anya Taylor-Joy', 'Charlie Day'],
          synopsis: 'A plumber named Mario travels through an underground labyrinth.',
          duration: 92,
          director: 'Aaron Horvath',
        ),
        Movie(
          id: 5,
          title: 'SPIDER-MAN: ACROSS THE SPIDER-VERSE',
          year: 2023,
          rating: 8.6,
          poster: 'https://image.tmdb.org/t/p/w500/8Vt6mWEReuy4Of61Lnj5Xj704m8.jpg',
          genres: ['Animation', 'Family'],
          cast: ['Shameik Moore', 'Hailee Steinfeld', 'Oscar Isaac'],
          synopsis: 'Miles Morales catapults across the multiverse.',
          duration: 140,
          director: 'Joaquim Dos Santos',
        ),
      ],
      'Fantasy': [
        Movie(
          id: 4,
          title: 'DUNE',
          year: 2021,
          rating: 8.0,
          poster: 'https://image.tmdb.org/t/p/w500/d5NXSklXo0qyIYkgV94XAgMIckC.jpg',
          genres: ['Adventure', 'Fantasy'],
          cast: ['Timothée Chalamet', 'Rebecca Ferguson', 'Oscar Isaac'],
          synopsis: 'A noble family becomes embroiled in a war for control.',
          duration: 155,
          director: 'Denis Villeneuve',
        ),
        Movie(
          id: 3,
          title: 'AVATAR: THE WAY OF WATER',
          year: 2022,
          rating: 7.7,
          poster: 'https://image.tmdb.org/t/p/w500/94xxm5701CzOdJdUEdIuwqZaowx.jpg',
          genres: ['Fantasy', 'Sci-Fi'],
          cast: ['Sam Worthington', 'Zoe Saldana', 'Sigourney Weaver'],
          synopsis: 'Jake Sully lives with his newfound family on Pandora.',
          duration: 192,
          director: 'James Cameron',
        ),
      ],
      'History': [
        Movie(
          id: 8,
          title: '300',
          year: 2006,
          rating: 7.6,
          poster: 'https://m.media-amazon.com/images/M/MV5BMjAzNTkzNjcxNl5BMl5BanBnXkFtZTYwNDA4NjE3._V1_.jpg',
          genres: ['Action', 'History'],
          cast: ['Gerard Butler', 'Lena Headey', 'David Wenham'],
          synopsis: 'King Leonidas and 300 men fight the Persians at Thermopylae.',
          duration: 117,
          director: 'Zack Snyder',
        ),
        Movie(
          id: 7,
          title: 'GLADIATOR',
          year: 2000,
          rating: 8.5,
          poster: 'https://m.media-amazon.com/images/M/MV5BMDliMmNhNDEtODUyOS00MjNlLTgxODEtN2U3NzIxMGVkZTA1L2ltYWdlXkEyXkFqcGdeQXVyNjU0OTQ0OTY@._V1_.jpg',
          genres: ['Action', 'History'],
          cast: ['Russell Crowe', 'Joaquin Phoenix', 'Connie Nielsen'],
          synopsis: 'A former Roman General sets out to exact vengeance.',
          duration: 155,
          director: 'Ridley Scott',
        ),
      ],
      'Horror': [
        Movie(
          id: 301,
          title: 'GET OUT',
          year: 2017,
          rating: 7.7,
          poster: 'https://m.media-amazon.com/images/M/MV5BMjUxMDQwNjcyNl5BMl5BanBnXkFtZTgwNzcwMzc0MTI@._V1_.jpg',
          genres: ['Horror'],
          cast: ['Daniel Kaluuya', 'Allison Williams', 'Bradley Whitford'],
          synopsis: 'A young African-American visits his white girlfriend\'s parents.',
          duration: 104,
          director: 'Jordan Peele',
        ),
        Movie(
          id: 302,
          title: 'A QUIET PLACE',
          year: 2018,
          rating: 7.5,
          poster: 'https://m.media-amazon.com/images/M/MV5BMjI0MDMzNTQ0M15BMl5BanBnXkFtZTgwMTM5NzM3NDM@._V1_.jpg',
          genres: ['Horror'],
          cast: ['Emily Blunt', 'John Krasinski', 'Millicent Simmonds'],
          synopsis: 'A family lives in silence while hiding from monsters.',
          duration: 90,
          director: 'John Krasinski',
        ),
        Movie(
          id: 306,
          title: 'THE SHINING',
          year: 1980,
          rating: 8.4,
          poster: 'https://m.media-amazon.com/images/M/MV5BZWFlYmY2MGEtZjVkYS00YzU4LTg0YjQtYzY1ZGE3NTA5NGQxXkEyXkFqcGdeQXVyMTQxNzMzNDI@._V1_.jpg',
          genres: ['Horror', 'Drama'],
          cast: ['Jack Nicholson', 'Shelley Duvall', 'Danny Lloyd'],
          synopsis: 'A family heads to an isolated hotel for the winter.',
          duration: 146,
          director: 'Stanley Kubrick',
        ),
      ],
      'Music': [
        Movie(
          id: 601,
          title: 'BOHEMIAN RHAPSODY',
          year: 2018,
          rating: 8.0,
          poster: 'https://m.media-amazon.com/images/M/MV5BOWFkYzQzMzUtYzkyNS00Y2NlLWI4ZmUtYzQ5ZmQxNzYwMTU2XkEyXkFqcGdeQXVyMTQxNzMzNDI@._V1_.jpg',
          genres: ['Music', 'Drama'],
          cast: ['Rami Malek', 'Lucy Boynton', 'Gwilym Lee'],
          synopsis: 'The story of Freddie Mercury and Queen.',
          duration: 134,
          director: 'Bryan Singer',
        ),
      ],
      'Mystery': [
        Movie(
          id: 13,
          title: 'THE DARK KNIGHT',
          year: 2008,
          rating: 9.0,
          poster: 'https://m.media-amazon.com/images/M/MV5BMTMxNTMwODM0NF5BMl5BanBnXkFtZTcwODAyMTk2Mw@@._V1_.jpg',
          genres: ['Action', 'Mystery'],
          cast: ['Christian Bale', 'Heath Ledger', 'Aaron Eckhart'],
          synopsis: 'Batman faces the Joker.',
          duration: 152,
          director: 'Christopher Nolan',
        ),
        Movie(
          id: 14,
          title: 'INCEPTION',
          year: 2010,
          rating: 8.8,
          poster: 'https://m.media-amazon.com/images/M/MV5BMjAxMzY3NjcxNF5BMl5BanBnXkFtZTcwNTI5OTM0Mw@@._V1_.jpg',
          genres: ['Action', 'Mystery'],
          cast: ['Leonardo DiCaprio', 'Joseph Gordon-Levitt', 'Ellen Page'],
          synopsis: 'A thief steals secrets through dream-sharing technology.',
          duration: 148,
          director: 'Christopher Nolan',
        ),
      ],
      'Romance': [
        Movie(
          id: 201,
          title: 'FORREST GUMP',
          year: 1994,
          rating: 8.8,
          poster: 'https://m.media-amazon.com/images/M/MV5BNWIwODRlZTUtY2U3ZS00Yzg1LWJhNzYtMmZiYmEyNmU1NjMzXkEyXkFqcGdeQXVyMTQxNzMzNDI@._V1_.jpg',
          genres: ['Drama', 'Romance'],
          cast: ['Tom Hanks', 'Robin Wright', 'Gary Sinise'],
          synopsis: 'The history of the United States from the 1950s to the 70s.',
          duration: 142,
          director: 'Robert Zemeckis',
        ),
      ],
      'Sci-Fi': [
        Movie(
          id: 6,
          title: 'THE MATRIX',
          year: 1999,
          rating: 8.7,
          poster: 'https://m.media-amazon.com/images/M/MV5BNzQzOTk3OTAtNDQ0Zi00ZTVkLWI0MTEtMDllZjNkYzNjNTc4L2ltYWdlXkEyXkFqcGdeQXVyNjU0OTQ0OTY@._V1_.jpg',
          genres: ['Action', 'Sci-Fi'],
          cast: ['Keanu Reeves', 'Laurence Fishburne', 'Carrie-Anne Moss'],
          synopsis: 'A computer hacker learns about the true nature of his reality.',
          duration: 136,
          director: 'Lana Wachowski',
        ),
        Movie(
          id: 14,
          title: 'INCEPTION',
          year: 2010,
          rating: 8.8,
          poster: 'https://m.media-amazon.com/images/M/MV5BMjAxMzY3NjcxNF5BMl5BanBnXkFtZTcwNTI5OTM0Mw@@._V1_.jpg',
          genres: ['Action', 'Sci-Fi'],
          cast: ['Leonardo DiCaprio', 'Joseph Gordon-Levitt', 'Ellen Page'],
          synopsis: 'A thief steals secrets through dream-sharing technology.',
          duration: 148,
          director: 'Christopher Nolan',
        ),
        Movie(
          id: 3,
          title: 'AVATAR: THE WAY OF WATER',
          year: 2022,
          rating: 7.7,
          poster: 'https://image.tmdb.org/t/p/w500/94xxm5701CzOdJdUEdIuwqZaowx.jpg',
          genres: ['Sci-Fi', 'Adventure'],
          cast: ['Sam Worthington', 'Zoe Saldana', 'Sigourney Weaver'],
          synopsis: 'Jake Sully lives with his newfound family on Pandora.',
          duration: 192,
          director: 'James Cameron',
        ),
      ],
      'Thriller': [
        Movie(
          id: 5,
          title: 'JOHN WICK',
          year: 2014,
          rating: 7.4,
          poster: 'https://m.media-amazon.com/images/M/MV5BMTU2NjA1ODgzMF5BMl5BanBnXkFtZTgwMTM2MTI4MjE@._V1_.jpg',
          genres: ['Action', 'Thriller'],
          cast: ['Keanu Reeves', 'Michael Nyqvist', 'Alfie Allen'],
          synopsis: 'An ex-hitman comes out of retirement.',
          duration: 101,
          director: 'Chad Stahelski',
        ),
        Movie(
          id: 13,
          title: 'THE DARK KNIGHT',
          year: 2008,
          rating: 9.0,
          poster: 'https://m.media-amazon.com/images/M/MV5BMTMxNTMwODM0NF5BMl5BanBnXkFtZTcwODAyMTk2Mw@@._V1_.jpg',
          genres: ['Action', 'Thriller'],
          cast: ['Christian Bale', 'Heath Ledger', 'Aaron Eckhart'],
          synopsis: 'Batman faces the Joker.',
          duration: 152,
          director: 'Christopher Nolan',
        ),
      ],
      'War': [
        Movie(
          id: 8,
          title: '300',
          year: 2006,
          rating: 7.6,
          poster: 'https://m.media-amazon.com/images/M/MV5BMjAzNTkzNjcxNl5BMl5BanBnXkFtZTYwNDA4NjE3._V1_.jpg',
          genres: ['Action', 'War'],
          cast: ['Gerard Butler', 'Lena Headey', 'David Wenham'],
          synopsis: 'King Leonidas and 300 men fight the Persians at Thermopylae.',
          duration: 117,
          director: 'Zack Snyder',
        ),
        Movie(
          id: 7,
          title: 'GLADIATOR',
          year: 2000,
          rating: 8.5,
          poster: 'https://m.media-amazon.com/images/M/MV5BMDliMmNhNDEtODUyOS00MjNlLTgxODEtN2U3NzIxMGVkZTA1L2ltYWdlXkEyXkFqcGdeQXVyNjU0OTQ0OTY@._V1_.jpg',
          genres: ['Action', 'War'],
          cast: ['Russell Crowe', 'Joaquin Phoenix', 'Connie Nielsen'],
          synopsis: 'A former Roman General sets out to exact vengeance.',
          duration: 155,
          director: 'Ridley Scott',
        ),
      ],
      'Western': [
        Movie(
          id: 801,
          title: 'DJANGO UNCHAINED',
          year: 2012,
          rating: 8.4,
          poster: 'https://m.media-amazon.com/images/M/MV5BMjIyNTQ5NjQ1OV5BMl5BanBnXkFtZTcwODg1OTcxOA@@._V1_.jpg',
          genres: ['Western', 'Drama'],
          cast: ['Jamie Foxx', 'Christoph Waltz', 'Leonardo DiCaprio'],
          synopsis: 'A slave teams up with a German bounty hunter.',
          duration: 165,
          director: 'Quentin Tarantino',
        ),
      ],
    };
  }

  // Build a bottom navigation item
  // Navigate to corresponding page
  Widget _buildNavItem(IconData icon, String label, int index) {
    final isSelected = _selectedNavIndex == index; //yashouf anhy bottom dayes 3aleh wa yetla3 asfar
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedNavIndex = index;
        });

        //Home
        if (index == 0) {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (context) => const HomeScreen()),
            (route) => false,
          );
          //search
        } else if (index == 1) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const SearchScreen(),
            ),
          );
          //profile
        } else if (index == 3) {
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
    // Main screen UI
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
                // Horizontal list of categories (Action, Comedy, etc.)
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: categories.length,
                  itemBuilder: (context, index) {
                    final category = categories[index]; // Get current category name
                    final isSelected = selectedCategory == category;
                    
                    return Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: GestureDetector(
                        onTap: () { // When user taps a category
                          setState(() {
                            selectedCategory = category; // Update selected category
                          });
                          _fetchMoviesByCategory(category); // Fetch movies for this category
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration( // Highlight selected category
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
           
           // Space between categories and grid
            const SizedBox(height: 20),

            // Movies grid section takes remaining space
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: isLoading // If loading show spinner
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: Colors.yellow,
                        ),
                      )
                    : isError // If error happened show error ui
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                // Error icon
                                Icon(
                                  Icons.error_outline,
                                  color: Colors.yellow,
                                  size: 60,
                                ),
                                const SizedBox(height: 20),
                                Text(               // Error message
                                  'Failed to load movies',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                  ),
                                ),
                                const SizedBox(height: 20),
                                // Retry button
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

                          // If no movies found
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
                              
                               // Show movies grid
                            : GridView.builder(
                                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2,
                                  crossAxisSpacing: 15,
                                  mainAxisSpacing: 20,
                                  childAspectRatio: 0.55,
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



// Bottom navigation bar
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


// Build a single movie card widget
  Widget _buildMovieCard(Movie movie) {
    return GestureDetector(
      // When user taps on the movie card
      onTap: () {
        Navigator.push(
          context,
          // Navigate to Movie Details Screen
          MaterialPageRoute(
            builder: (context) => MovieDetailsScreen(movie: movie),
          ),
        );
      },
      child: Container(
        // Card styling (shadow + rounded corners)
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
        child: ClipRRect(
          // Clip image to rounded corners
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            width: double.infinity,
            height: double.infinity,
            child: Stack(
              // Stack allows layering (image + overlay text)
              children: [
                // Movie poster image fills entire card
                Positioned.fill(
                  child: Image.network(
                    movie.poster,
                    fit: BoxFit.cover,
                    // Show loading indicator while image loads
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
                    // Show fallback UI if image fails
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
                
                // Bottom overlay (gradient + text info)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter, 
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withOpacity(0.7),
                          Colors.black.withOpacity(0.95),
                        ],
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        /// Rating row (⭐ + number)
                        Row(
                          children: [
                            Icon(Icons.star, color: Colors.yellow, size: 12),
                            const SizedBox(width: 4),
                            Text(
                              movie.rating.toStringAsFixed(1),
                              style: const TextStyle(color: Colors.white, fontSize: 11),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          movie.title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          movie.year.toString(),
                          style: TextStyle(color: Colors.grey[400], fontSize: 10),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}