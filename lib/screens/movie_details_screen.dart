import 'package:flutter/material.dart';
import '../models/movie.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart'; // de btft7 links bra el app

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
  int likes = 0;
  int duration = 0;
  double rating = 0.0;
  String summary = '';
  List<Map<String, String>> castMembers = [];
  String? videoId;

  @override
  void initState() {
    // lma bft7 el movie el details de btban
    super.initState();
    rating = widget.movie.rating;
    duration = widget.movie.duration ?? 120;
    summary = widget.movie.synopsis ?? '';
    likes = (rating * 10000).toInt();
    _saveToHistory();
    _fetchMovieDetails();
    _fetchSimilarMovies();
    _getTrailerId();
  }

  Future<void> _saveToHistory() async {
    // hna hn3ml save ll movie aly d5lna 3lh fe el history
    try {
      final prefs = await SharedPreferences.getInstance();
      final historyJson = prefs.getString('movie_history');
      List<dynamic> historyList = [];

      if (historyJson != null && historyJson.isNotEmpty) {
        historyList = json.decode(historyJson);
        historyList.removeWhere((movie) => movie['id'] == widget.movie.id);
      }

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

      if (historyList.length > 20) {
        // hna hn5ly el list 20 movie bs w n4yl el 2adem
        historyList = historyList.take(20).toList();
      }

      await prefs.setString('movie_history', json.encode(historyList));
    } catch (e) {
      print('Error saving to history: $e');
    }
  }

  // Save to Watch List when user watches
  Future<void> _saveToWatchList() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final watchListJson = prefs.getString(
        'watch_list',
      ); // hna bngyb el list aly asmha watch list
      List<dynamic> watchList = []; // lw mfe4 7ga ybda2 list fadya
      // hna bn7wl JSON string l list 7a2y2ya fe el dart
      if (watchListJson != null && watchListJson.isNotEmpty) {
        watchList = json.decode(watchListJson);
        // Check if movie already in watch list
        bool alreadyExists = watchList.any(
          (movie) => movie['id'] == widget.movie.id,
        );
        if (alreadyExists) {
          print('Movie already in watch list');
          return;
        }
      }

      // Add movie to watch list - MAKE SURE POSTER IS SAVED
      watchList.add({
        'id': widget.movie.id,
        'title': widget.movie.title,
        'year': widget.movie.year,
        'rating': widget.movie.rating,
        'poster': widget.movie.poster,
        'genres': widget.movie.genres,
        'cast': widget.movie.cast,
        'synopsis': widget.movie.synopsis ?? '',
        'duration': widget.movie.duration ?? 120,
        'dateAdded': DateTime.now().toIso8601String(),
      });
      // by7wl el list ly JSON string
      await prefs.setString('watch_list', json.encode(watchList));
      print('✅ Movie saved to watch list: ${widget.movie.title}');
      print('✅ Poster URL: ${widget.movie.poster}');

      // Show snackbar notification
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${widget.movie.title} added to Watch List'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      print('Error saving to watch list: $e');
    }
  }

  // Get trailer ID
  Future<void> _getTrailerId() async {
    final localId = _getLocalTrailerId(widget.movie.title);
    if (localId != null) {
      setState(() {
        videoId = localId;
      });
      print('✅ Using local trailer: $videoId');
      return;
    }

    await _fetchTrailerFromTMDB();

    if (videoId == null) {
      setState(() {
        videoId = 'uYB3YjDGx3s';
      });
      print('⚠️ Using default trailer');
    }
  }

  String? _getLocalTrailerId(String movieTitle) {
    final title = movieTitle.toLowerCase();

    final Map<String, String> trailers = {
      'the dark knight': 'EXeTwQWrcwY',
      'dark knight': 'EXeTwQWrcwY',
      'batman': 'EXeTwQWrcwY',
      'inception': 'QjKOQhR7w9A',
      'the matrix': 'SUXWAEX2jlg',
      'matrix': 'SUXWAEX2jlg',
      'fight club': '6hB3S9bIaco',
      'the godfather': '5MUah3nFZ-w',
      'godfather': '5MUah3nFZ-w',
      'shawshank redemption': '6hB3S9bIaco',
      'shawshank': '6hB3S9bIaco',
      'interstellar': 'zSWdZVtXT7E',
      'avengers endgame': 'TcMBFSGVi1c',
      'avengers': 'TcMBFSGVi1c',
      'john wick': 'Uv9ZcX2Z3mI',
      'gladiator': 'P5ieIbInFpg',
      'titanic': 'kVRrwiAXxY4',
      'pulp fiction': 's7EdQ4FqbhY',
      'forrest gump': 'uPIEn3K3YUk',
      'star wars': 'Q0CbN8sfhLY',
      'joker': 't433PEQGErc',
      'parasite': '5xH0HfJHsaY',
      'frozen': 'TbQm5doF_Uc',
      'lion king': '4sj1MT05lAA',
      'jurassic park': 'lc0UehYemQA',
      'back to the future': 'qvsgGtivCgs',
      'indiana jones': 'b7LnoXH29to',
      'lord of the rings': 'V75dMMIW2B4',
      'harry potter': 'VyHV0BRtdxo',
      'iron man': '8ugaeA8iRkY',
      'spider man': 'U2D4OZCYXaA',
      'captain america': 'Ue4PCI0NamI',
      'thor': 'uHPNfIk2JrY',
      'black panther': 'xjDjIWPwcPU',
      'deadpool': 'Xithigfg7dA',
      'wonder woman': '1Q8fG0TtVAY',
      'aquaman': '2wcj6SrX4zw',
      'mission impossible': '2m1drlOZSDw',
      'terminator': 'j3HUUyqE0kE',
      'die hard': 'jaJuwKCmJbY',
      'top gun': 'giXco2jaZ_4',
      'rocky': '8L0FZux8kLI',
      'the prestige': 'o4gHCmTQDVI',
      'django unchained': 'eUdM9vrCbow',
      'kill bill': '7kSuas6mRpk',
      'the shining': '5Cb3ik6zP2I',
      'halloween': '5Cb3ik6zP2I',
      'scream': 'A3GTLjUyGQ4',
      'the conjuring': 'k10qPw1qkSo',
      'conjuring': 'k10qPw1qkSo',
      'insidious': 'zuZnRUcoWos',
      'it': '7no56Zw1e20',
      'a quiet place': 'WR0I5FmgTLU',
      'get out': 'sRfnevzM9hQ',
      'us': 'hNCmb-4oXJA',
      'oppenheimer': 'uYB3YjDGx3s',
      'barbie': 'pBk4NYhWNMM',
      'dune': 'n9xhJrPXop4',
    };

    for (final entry in trailers.entries) {
      if (title.contains(entry.key)) {
        return entry.value;
      }
    }

    return null;
  }

  // hna bndwr 3la el film b2smo w ngyb el id bta3o w el videos w t5tar awl trailer 3la el youtube w t5zno fe videoId
  Future<void> _fetchTrailerFromTMDB() async {
    try {
      //hna byb3t asm el film ll TMDB w yrg3 list ll movies el mo4bha
      final searchUrl =
          'https://api.themoviedb.org/3/search/movie?api_key=15d2ea6d0dc1d476efbca3eba2b9bbfb&query=${Uri.encodeComponent(widget.movie.title)}';
      final searchResponse = await http.get(Uri.parse(searchUrl));

      if (searchResponse.statusCode == 200) {
        //by7wl el data mn JSON l dart map
        final searchData = json.decode(searchResponse.body);
        final results =
            searchData['results'] as List?; // w bya5od el results al l2aha

        if (results != null && results.isNotEmpty) {
          // lw fe results by5wd awl result
          final tmdbMovieId = results[0]['id'];
          //hna bngyb kol el videos el mortbta b el film
          final videosUrl =
              'https://api.themoviedb.org/3/movie/$tmdbMovieId/videos?api_key=15d2ea6d0dc1d476efbca3eba2b9bbfb';
          final videosResponse = await http.get(Uri.parse(videosUrl));

          if (videosResponse.statusCode == 200) {
            // hna b n read el videos
            final videosData = json.decode(videosResponse.body);
            final videos = videosData['results'] as List?;

            for (var video in videos ?? []) {
              final type = video['type'] ?? '';
              final site = video['site'] ?? '';
              if ((type == 'Trailer' || type == 'Teaser') &&
                  site == 'YouTube') {
                setState(() {
                  videoId = video['key'];
                });
                print('✅ Found TMDB trailer: $videoId');
                return;
              }
            }
          }
        }
      }
    } catch (e) {
      print('Error fetching from TMDB: $e');
    }
  }

  // Play movie - SAVES TO WATCH LIST
  void _playMovie() async {
    if (videoId != null && videoId!.isNotEmpty) {
      // Save to watch list when user watches
      await _saveToWatchList();

      final youtubeUrl = 'https://www.youtube.com/watch?v=${videoId!}';
      final Uri uri = Uri.parse(youtubeUrl);

      try {
        if (await canLaunchUrl(uri)) {
          //hna 3l4an yfta7 el youtube bra el app
          await launchUrl(uri, mode: LaunchMode.externalApplication);
          print('✅ Movie opened successfully');
        } else {
          // lw mfta74 ytal3 dialog fe el link
          _showCopyLinkDialog(youtubeUrl);
        }
      } catch (e) {
        print('Error opening movie: $e');
        _showCopyLinkDialog(youtubeUrl);
      }
    } else {
      // hna lw mfe4 videoId
      _showNoTrailerDialog();
    }
  }

  void _showCopyLinkDialog(String url) {
    //hna lw el youtube mfta74 lw7do dh zy box byzhl 3l4an tft7 el link ydwyn
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A1A),
        title: const Text(
          'Watch Movie',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Click below to open the movie:',
              style: TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.grey[900],
                borderRadius: BorderRadius.circular(8),
              ),
              child: SelectableText(
                url,
                style: const TextStyle(color: Colors.blue, fontSize: 12),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Cancel',
              style: TextStyle(color: Colors.white70),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await launchUrl(
                Uri.parse(url),
                mode: LaunchMode.externalApplication,
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Open'),
          ),
        ],
      ),
    );
  }

  void _showNoTrailerDialog() {
    //hna lw mfe4 trailer yfta7 el youtube search
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A1A),
        title: const Text(
          'No Video Available',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        content: Text(
          'No video found for "${widget.movie.title}". Search YouTube?',
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Cancel',
              style: TextStyle(color: Colors.white70),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              final searchUrl =
                  'https://www.youtube.com/results?search_query=${Uri.encodeComponent(widget.movie.title)}+trailer';
              await launchUrl(
                Uri.parse(searchUrl),
                mode: LaunchMode.externalApplication,
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Search YouTube'),
          ),
        ],
      ),
    );
  }

  Future<void> _fetchMovieDetails() async {
    try {
      final proxyUrl =
          'https://corsproxy.io/?'; //hna bnb3t request bntlob el movie id w swar w el momslen
      final url =
          'https://yts.mx/api/v2/movie_details.json?movie_id=${widget.movie.id}&with_images=true&with_cast=true';
      // hna byb3t get request ly YTS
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
        // na5od el screenshots w lw mfe4 n3ml list gdeda
        final screenshotsData = movieData['medium_screenshots'] ?? [];
        final List<String> screenshotUrls = [];
        //nt2kd an el swr mwgoda
        if (screenshotsData is List && screenshotsData.isNotEmpty) {
          for (var screenshot in screenshotsData) {
            if (screenshot is Map && screenshot['image'] != null) {
              screenshotUrls.add(screenshot['image'].toString());
            } else if (screenshot is String) {
              screenshotUrls.add(screenshot);
            }
          }
        }

        final runtime =
            movieData['runtime'] ??
            widget.movie.duration ??
            120; // n4of modt el film
        final movieRating =
            (movieData['rating'] as num?)?.toDouble() ??
            widget.movie.rating; // el rate
        final synopsis = movieData['synopsis']?.toString() ?? ''; // el mol5s

        if (screenshotUrls.isEmpty ||
            synopsis.isEmpty ||
            synopsis == 'No description available.') {
          await _fetchFromTMDB(); // lw mfe4 yro7 ygbhm mn TMDB
          return;
        }

        setState(() {
          screenshots = screenshotUrls;
          duration = runtime;
          rating = movieRating;
          summary = synopsis;
          likes = (movieRating * 10000).toInt();
          isLoading = false;
        });
      } else {
        await _fetchFromTMDB();
      }
    } catch (e) {
      await _fetchFromTMDB();
    }
  }

  // de 3l4an ngyb swar el actor mn asmo ytl3lna el swra
  Future<String> _getActorImage(String actorName) async {
    try {
      final encodedName = Uri.encodeComponent(actorName);
      final proxyUrl = 'https://corsproxy.io/?';
      final url =
          'https://api.themoviedb.org/3/search/person?api_key=15d2ea6d0dc1d476efbca3eba2b9bbfb&query=$encodedName';

      final response = await http.get(
        Uri.parse('$proxyUrl${Uri.encodeComponent(url)}'),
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
    return 'https://image.tmdb.org/t/p/w500/wwemzKWzjKYJFfCeiB57q3r4Bcm.png';
  }

  // bngyb el movie screenshots mn el TMDB b asm el movie bn7wlo l url
  Future<List<String>> _getMovieScreenshotsFromTMDB(String movieTitle) async {
    try {
      final encodedTitle = Uri.encodeComponent(movieTitle);
      final proxyUrl = 'https://corsproxy.io/?';

      final searchUrl =
          'https://api.themoviedb.org/3/search/movie?api_key=15d2ea6d0dc1d476efbca3eba2b9bbfb&query=$encodedTitle';

      final searchResponse = await http.get(
        Uri.parse('$proxyUrl${Uri.encodeComponent(searchUrl)}'),
      );

      if (searchResponse.statusCode == 200) {
        final searchData = json.decode(searchResponse.body);
        final results = searchData['results'] as List?;

        if (results != null && results.isNotEmpty) {
          final movieId = results[0]['id'];

          final imagesUrl =
              'https://api.themoviedb.org/3/movie/$movieId/images?api_key=15d2ea6d0dc1d476efbca3eba2b9bbfb';

          final imagesResponse = await http.get(
            Uri.parse('$proxyUrl${Uri.encodeComponent(imagesUrl)}'),
          );

          if (imagesResponse.statusCode == 200) {
            final imagesData = json.decode(imagesResponse.body);
            final backdrops = imagesData['backdrops'] as List?;

            if (backdrops != null && backdrops.isNotEmpty) {
              final screenshotsList = <String>[];
              for (var i = 0; i < backdrops.length && i < 4; i++) {
                final filePath = backdrops[i]['file_path']?.toString();
                if (filePath != null && filePath.isNotEmpty) {
                  screenshotsList.add(
                    'https://image.tmdb.org/t/p/w500$filePath',
                  );
                }
              }
              if (screenshotsList.isNotEmpty) {
                return screenshotsList;
              }
            }
          }
        }
      }
    } catch (e) {
      print('Error fetching screenshots from TMDB: $e');
    }
    return [];
  }

  // de bt4ta8l lw YTS aly fo2 fa4l 3l4an ngeb el details brdo
  Future<void> _fetchFromTMDB() async {
    try {
      final encodedTitle = Uri.encodeComponent(widget.movie.title);
      final proxyUrl = 'https://corsproxy.io/?';

      final searchUrl =
          'https://api.themoviedb.org/3/search/movie?api_key=15d2ea6d0dc1d476efbca3eba2b9bbfb&query=$encodedTitle&year=${widget.movie.year}';

      final searchResponse = await http.get(
        Uri.parse('$proxyUrl${Uri.encodeComponent(searchUrl)}'),
      );

      if (searchResponse.statusCode == 200) {
        final searchData = json.decode(searchResponse.body);
        final results = searchData['results'] as List?;

        if (results != null && results.isNotEmpty) {
          final movieId = results[0]['id'];

          final detailsUrl =
              'https://api.themoviedb.org/3/movie/$movieId?api_key=15d2ea6d0dc1d476efbca3eba2b9bbfb';

          final detailsResponse = await http.get(
            Uri.parse('$proxyUrl${Uri.encodeComponent(detailsUrl)}'),
          );

          if (detailsResponse.statusCode == 200) {
            final detailsData = json.decode(detailsResponse.body);

            final tmdbSummary =
                detailsData['overview']?.toString() ??
                'No description available.';
            final tmdbDuration = detailsData['runtime'] ?? 120;
            final tmdbRating =
                (detailsData['vote_average'] as num?)?.toDouble() ?? 7.0;

            final tmdbScreenshots = await _getMovieScreenshotsFromTMDB(
              widget.movie.title,
            );

            final creditsUrl =
                'https://api.themoviedb.org/3/movie/$movieId/credits?api_key=15d2ea6d0dc1d476efbca3eba2b9bbfb';

            final creditsResponse = await http.get(
              Uri.parse('$proxyUrl${Uri.encodeComponent(creditsUrl)}'),
            );

            List<Map<String, String>> tmdbCast = [];
            if (creditsResponse.statusCode == 200) {
              final creditsData = json.decode(creditsResponse.body);
              final castList = creditsData['cast'] as List?;

              if (castList != null && castList.isNotEmpty) {
                for (var i = 0; i < castList.length && i < 6; i++) {
                  final castMember = castList[i];
                  final name =
                      castMember['name']?.toString() ?? 'Unknown Actor';
                  final character =
                      castMember['character']?.toString() ??
                      'Unknown Character';
                  final profilePath = castMember['profile_path']?.toString();

                  String imageUrl =
                      'https://image.tmdb.org/t/p/w500/wwemzKWzjKYJFfCeiB57q3r4Bcm.png';
                  if (profilePath != null && profilePath.isNotEmpty) {
                    imageUrl = 'https://image.tmdb.org/t/p/w500$profilePath';
                  }

                  tmdbCast.add({
                    'name': name,
                    'character': character,
                    'image': imageUrl,
                  });
                }
              }
            }

            setState(() {
              screenshots = tmdbScreenshots;
              duration = tmdbDuration;
              rating = tmdbRating;
              summary = tmdbSummary;
              likes = (tmdbRating * 10000).toInt();
              castMembers = tmdbCast;
              isLoading = false;
            });
            return;
          }
        }
      }

      _useDefaultData();
    } catch (e) {
      _useDefaultData();
    }
  }

  void _useDefaultData() {
    setState(() {
      screenshots = [];
      castMembers = [];
      isLoading = false;
    });
  }

  // de el movies aly 4bah el movie aly ana fat7o
  Future<void> _fetchSimilarMovies() async {
    try {
      final proxyUrl = 'https://corsproxy.io/?';
      final url =
          'https://yts.mx/api/v2/movie_suggestions.json?movie_id=${widget.movie.id}';

      final response = await http.get(
        Uri.parse('$proxyUrl${Uri.encodeComponent(url)}'),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final movies = data['data']['movies'] as List?;

        if (movies != null && movies.isNotEmpty) {
          final similarList = <Map<String, dynamic>>[];
          for (var i = 0; i < movies.length && i < 4; i++) {
            // el loop de 3l4an na5od awl 4 movies bs
            final movie = movies[i];
            if (movie['id'] != widget.movie.id) {
              // 3l4an el film aly ana ft7o mygy4 tany
              similarList.add({
                'id': movie['id'],
                'title': movie['title'],
                'year': movie['year'],
                'rating': (movie['rating'] as num?)?.toDouble() ?? 7.0,
                'poster':
                    movie['medium_cover_image'] ??
                    movie['large_cover_image'] ??
                    widget.movie.poster,
                'genres': movie['genres'] is List
                    ? (movie['genres'] as List<dynamic>)
                          .map((g) => g.toString())
                          .toList()
                    : [],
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
      await _fetchSimilarMoviesFromTMDB(); // lw el YTS fa4l
    } catch (e) {
      await _fetchSimilarMoviesFromTMDB();
    }
  }

  // lw el YTS fa4l fe el Similar Movies
  Future<void> _fetchSimilarMoviesFromTMDB() async {
    try {
      final encodedTitle = Uri.encodeComponent(widget.movie.title);
      final proxyUrl = 'https://corsproxy.io/?';
      final searchUrl =
          'https://api.themoviedb.org/3/search/movie?api_key=15d2ea6d0dc1d476efbca3eba2b9bbfb&query=$encodedTitle&year=${widget.movie.year}';

      final searchResponse = await http.get(
        Uri.parse('$proxyUrl${Uri.encodeComponent(searchUrl)}'),
      );

      if (searchResponse.statusCode == 200) {
        final searchData = json.decode(searchResponse.body);
        final results = searchData['results'] as List?;
        if (results != null && results.isNotEmpty) {
          final movieId = results[0]['id'];
          final similarUrl =
              'https://api.themoviedb.org/3/movie/$movieId/similar?api_key=15d2ea6d0dc1d476efbca3eba2b9bbfb';

          final similarResponse = await http.get(
            Uri.parse('$proxyUrl${Uri.encodeComponent(similarUrl)}'),
          );

          if (similarResponse.statusCode == 200) {
            final similarData = json.decode(similarResponse.body);
            final similarResults = similarData['results'] as List?;
            if (similarResults != null && similarResults.isNotEmpty) {
              final similarList = <Map<String, dynamic>>[];
              for (var i = 0; i < similarResults.length && i < 4; i++) {
                final movie = similarResults[i];
                final posterPath = movie['poster_path']?.toString();
                similarList.add({
                  'id': movie['id'] ?? 0,
                  'title': movie['title'] ?? 'Unknown Title',
                  'year':
                      movie['release_date']?.toString().substring(0, 4) ??
                      '2023',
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
      _setGenreBasedSimilarMovies(); // wl  lw el TMDB fa4l brdo y3rd movies gahza
    } catch (e) {
      _setGenreBasedSimilarMovies();
    }
  }

  // wl  lw el TMDB fa4l brdo y3rd movies gahza
  void _setGenreBasedSimilarMovies() {
    final currentGenres = widget.movie.genres;
    Map<String, List<Map<String, dynamic>>> genreMovies = {
      'Action': [
        {
          'id': 1001,
          'title': 'JOHN WICK: CHAPTER 4',
          'year': 2023,
          'rating': 7.7,
          'poster':
              'https://image.tmdb.org/t/p/w500/vZloFAK7NmvMGKE7VkF5UHaz0I.jpg',
        },
        {
          'id': 1002,
          'title': 'MISSION: IMPOSSIBLE 7',
          'year': 2023,
          'rating': 7.5,
          'poster':
              'https://image.tmdb.org/t/p/w500/NNxYkU70HPurnNCSiCjYAmacwm.jpg',
        },
        {
          'id': 1003,
          'title': 'THE BATMAN',
          'year': 2022,
          'rating': 7.8,
          'poster':
              'https://image.tmdb.org/t/p/w500/seyWFgGInaLqW7nOZvu0V95aOx8.jpg',
        },
        {
          'id': 1004,
          'title': 'TOP GUN: MAVERICK',
          'year': 2022,
          'rating': 8.2,
          'poster':
              'https://image.tmdb.org/t/p/w500/62HCnUTziyWcpDaBO2i1DX17ljH.jpg',
        },
      ],
      'Drama': [
        {
          'id': 2001,
          'title': 'THE SHAWSHANK REDEMPTION',
          'year': 1994,
          'rating': 9.3,
          'poster':
              'https://image.tmdb.org/t/p/w500/q6y0Go1tsGEsmtFryDOJo3dEmqu.jpg',
        },
        {
          'id': 2002,
          'title': 'THE GODFATHER',
          'year': 1972,
          'rating': 9.2,
          'poster':
              'https://image.tmdb.org/t/p/w500/3bhkrj58Vtu7enYsRolD1fZdja1.jpg',
        },
        {
          'id': 2003,
          'title': 'FORREST GUMP',
          'year': 1994,
          'rating': 8.8,
          'poster':
              'https://image.tmdb.org/t/p/w500/saHP97rTPS5eLmrLQEcANmKrsFl.jpg',
        },
      ],
      'Comedy': [
        {
          'id': 3001,
          'title': 'SUPERBAD',
          'year': 2007,
          'rating': 7.6,
          'poster':
              'https://image.tmdb.org/t/p/w500/ek8e8txUyUwd2BNqj6lFEerJXHg.jpg',
        },
        {
          'id': 3002,
          'title': 'THE HANGOVER',
          'year': 2009,
          'rating': 7.7,
          'poster':
              'https://image.tmdb.org/t/p/w500/uluhlXubGu1VxU63X9VHCLWDAYP.jpg',
        },
      ],
      'Horror': [
        {
          'id': 5001,
          'title': 'THE CONJURING',
          'year': 2013,
          'rating': 7.5,
          'poster':
              'https://image.tmdb.org/t/p/w500/wVYREutTvI2tmxr6ujrHT704wGF.jpg',
        },
        {
          'id': 5002,
          'title': 'A QUIET PLACE',
          'year': 2018,
          'rating': 7.5,
          'poster':
              'https://image.tmdb.org/t/p/w500/nAU74GmpUk7t5ik1Ep3bufwDq4n.jpg',
        },
      ],
    };

    String mainGenre = 'Action';
    for (final genre in currentGenres) {
      if (genreMovies.containsKey(genre)) {
        mainGenre = genre;
        break;
      }
    }

    setState(() {
      similarMovies = genreMovies[mainGenre] ?? genreMovies['Action']!;
    });
  }

  // de bt7sn 4akl el title fe el screen bt2smo kol 20 7rf fe str
  List<String> _splitTitle(String title) {
    List<String> words = title.split(' ');
    List<String> lines = [];
    String currentLine = '';

    for (String word in words) {
      if ((currentLine + word).length > 20) {
        lines.add(currentLine.trim());
        currentLine = word + ' ';
      } else {
        currentLine += word + ' ';
      }
    }
    if (currentLine.isNotEmpty) {
      lines.add(currentLine.trim());
    }
    return lines;
  }

  // de el widget bta3t el screenshot
  Widget buildScreenshot({required String imageUrl}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(
        12,
      ), // hna bn5ly el swra rounded corners
      child: Image.network(
        imageUrl,
        width: double.infinity,
        height: 200,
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
            height: 200,
            color: Colors.grey[900],
            child: const Center(child: Icon(Icons.error, color: Colors.grey)),
          );
        },
      ),
    );
  }

  // el widget de bta3t el cast card
  Widget _buildCastCard({
    required String name,
    required String character,
    required String imageUrl,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A1A),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(12),
              bottomLeft: Radius.circular(12),
            ),
            child: Image.network(
              imageUrl,
              width: 80,
              height: 80,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Container(
                width: 80,
                height: 80,
                color: Colors.grey[800],
                child: const Icon(
                  Icons.person,
                  color: Colors.white60,
                  size: 40,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  character,
                  style: TextStyle(color: grey400, fontSize: 14),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  //el widget de bta3t Similar Movie Card
  Widget _buildSimilarMovieCard({required Map<String, dynamic> movieData}) {
    return GestureDetector(
      onTap: () {
        final similarMovie = Movie(
          id: movieData['id'],
          title: movieData['title'],
          year: movieData['year'],
          rating: movieData['rating'],
          poster: movieData['poster'],
          genres: movieData['genres'] is List
              ? List<String>.from(movieData['genres'])
              : [],
          cast: [],
          synopsis: '',
          director: '',
        );
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => MovieDetailsScreen(movie: similarMovie),
          ),
        ); //3l4an lw fta7t el film
      },
      child: Container(
        // dh 4akl el card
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
          // 3l4an n7ot fo2 el swra el rate w kda
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                movieData['poster'],
                width: double.infinity,
                height: double.infinity,
                fit: BoxFit.cover,
                loadingBuilder: (context, child, loadingProgress) =>
                    loadingProgress == null
                    ? child
                    : Center(
                        child: CircularProgressIndicator(color: Colors.yellow),
                      ),
                errorBuilder: (context, error, stackTrace) => Container(
                  color: Colors.grey[900],
                  child: const Center(
                    child: Icon(Icons.movie, color: Colors.grey, size: 50),
                  ),
                ),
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
                    const Icon(Icons.star, color: Colors.yellow, size: 14),
                  ],
                ),
              ),
            ),
            Positioned(
              // el title
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Colors.black.withOpacity(0.8)],
                  ),
                ),
                child: Text(
                  movieData['title'],
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    List<String> titleLines = _splitTitle(widget.movie.title);

    return Scaffold(
      backgroundColor: Colors.black,
      body: isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.yellow))
          : CustomScrollView(
              slivers: [
                //3mlnha slivers 3l4an el header yt7rk m3 el scroll
                SliverAppBar(
                  expandedHeight:
                      MediaQuery.of(context).size.height * 0.7, // swra kbera
                  stretch: true, // btts7b bt2syr el zoom
                  pinned: true, // tfdl mwgoda fo2 w ana b scroll
                  backgroundColor: Colors.black,
                  flexibleSpace: FlexibleSpaceBar(
                    stretchModes: const [
                      StretchMode.zoomBackground,
                      StretchMode.blurBackground,
                    ],
                    background: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.network(
                          widget.movie.poster.isNotEmpty
                              ? widget.movie.poster
                              : 'https://image.tmdb.org/t/p/original/wemzkWzjKYJFFceiB57q3r4Bcm.png',
                          fit: BoxFit.cover,
                        ),
                        //el klam fo2 el image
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
                          color: isSaved ? Colors.yellow : Colors.white,
                          size: 24,
                        ),
                      ),
                      onPressed: () async {
                        setState(() {
                          isSaved = !isSaved;
                        });
                        if (isSaved) {
                          await _saveToWatchList();
                        }
                      },
                    ),
                  ],
                ),
                SliverToBoxAdapter(
                  //hna kol 7ga aly t7t el image
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 20,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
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

                        // WATCH BUTTON - Saves to Watch List and opens video
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFE50914),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: _playMovie,
                            child: const Text(
                              '🎬 WATCH',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 20),

                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            Column(
                              children: [
                                const Icon(
                                  Icons.star,
                                  color: Colors.yellow,
                                  size: 24,
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  rating.toStringAsFixed(1),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const Text(
                                  'Rating',
                                  style: TextStyle(
                                    color: grey400,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                            Column(
                              children: [
                                const Icon(
                                  Icons.access_time,
                                  color: Colors.yellow,
                                  size: 24,
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  '$duration min',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const Text(
                                  'Duration',
                                  style: TextStyle(
                                    color: grey400,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                            Column(
                              children: [
                                const Icon(
                                  Icons.favorite,
                                  color: Colors.yellow,
                                  size: 24,
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  '${(likes / 1000).toStringAsFixed(1)}K',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const Text(
                                  'Likes',
                                  style: TextStyle(
                                    color: grey400,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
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
                            children: screenshots
                                .take(3)
                                .map(
                                  (imageUrl) => Padding(
                                    padding: const EdgeInsets.only(bottom: 15),
                                    child: buildScreenshot(imageUrl: imageUrl),
                                  ),
                                )
                                .toList(),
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
                                    style: TextStyle(
                                      color: grey400,
                                      fontSize: 16,
                                    ),
                                  ),
                                ),
                              )
                            : GridView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                gridDelegate:
                                    const SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: 2,
                                      crossAxisSpacing: 20,
                                      mainAxisSpacing: 20,
                                      childAspectRatio: 0.7,
                                    ),
                                itemCount: similarMovies.length,
                                itemBuilder: (context, index) =>
                                    _buildSimilarMovieCard(
                                      movieData: similarMovies[index],
                                    ),
                              ),

                        const SizedBox(height: 40),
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
                            summary.isNotEmpty
                                ? summary
                                : 'No description available.',
                            style: TextStyle(
                              color: grey400,
                              fontSize: 16,
                              height: 1.6,
                            ),
                            textAlign: TextAlign.justify,
                          ),
                        ),
                        const SizedBox(height: 40),

                        if (castMembers.isNotEmpty) ...[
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
                            children: castMembers
                                .take(6)
                                .map(
                                  (cast) => Padding(
                                    padding: const EdgeInsets.only(bottom: 15),
                                    child: _buildCastCard(
                                      name: cast['name']!,
                                      character: cast['character']!,
                                      imageUrl: cast['image']!,
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                          const SizedBox(height: 40),
                        ],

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
                          children: widget.movie.genres
                              .map(
                                (genre) => Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 10,
                                  ),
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
                                ),
                              )
                              .toList(),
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
}
