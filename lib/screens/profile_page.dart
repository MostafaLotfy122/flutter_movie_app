import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'edit_profile_page.dart';
import '../services/auth_service.dart';
import '../models/movie.dart';
import 'movie_details_screen.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<Movie> watchListMovies = [];
  List<Movie> historyMovies = [];
  bool isLoading = true;
  bool isLoadingWatchList = false;
  bool isLoadingHistory = false;
  String userName = 'User';
  String userPhone = '';
  String userAvatar = 'assets/images/gamer1.png';
  int _selectedNavIndex = 3;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadUserData();
    _loadHistory();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadUserData() async {
    try {
      final user = await AuthService.getCurrentUser();
      if (user != null) {
        setState(() {
          userName = user.name.isNotEmpty ? user.name : 'User';
          userPhone = user.phone ?? '';
          userAvatar = user.avatar.isNotEmpty ? user.avatar : 'assets/images/gamer1.png';
        });
      }
    } catch (e) {
      print('Error loading user data: $e');
      // Use defaults if error occurs
      setState(() {
        userName = 'User';
        userPhone = '';
        userAvatar = 'assets/images/gamer1.png';
      });
    }
    
    await _loadWatchList();
  }

  Future<void> _loadWatchList() async {
    try {
      setState(() {
        isLoadingWatchList = true;
      });

      await Future.delayed(const Duration(milliseconds: 300));
      
      setState(() {
        watchListMovies = [];
        isLoadingWatchList = false;
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        isLoadingWatchList = false;
        isLoading = false;
      });
    }
  }

  Future<void> _loadHistory() async {
    try {
      setState(() {
        isLoadingHistory = true;
      });

      final prefs = await SharedPreferences.getInstance();
      final historyJson = prefs.getString('movie_history');
      
      if (historyJson != null && historyJson.isNotEmpty) {
        final historyList = json.decode(historyJson) as List;
        final loadedMovies = historyList.map((movieJson) => Movie.fromJson(movieJson)).toList();
        
        setState(() {
          historyMovies = loadedMovies;
        });
      }
      
      setState(() {
        isLoadingHistory = false;
      });
    } catch (e) {
      print('Error loading history: $e');
      setState(() {
        isLoadingHistory = false;
      });
    }
  }

  void _saveToHistory(Movie movie) async {
    try {
      if (historyMovies.any((m) => m.id == movie.id)) {
        historyMovies.removeWhere((m) => m.id == movie.id);
      }
      
      setState(() {
        historyMovies.insert(0, movie);
      });
      
      final List<Movie> toSave = historyMovies.take(20).toList();
      final prefs = await SharedPreferences.getInstance();
      final historyJson = json.encode(toSave.map((movie) => movie.toJson()).toList());
      await prefs.setString('movie_history', historyJson);
    } catch (e) {
      print('Error saving to history: $e');
    }
  }

  void _logout() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A1A),
        title: const Text(
          'Exit',
          style: TextStyle(color: Colors.white),
        ),
        content: const Text(
          'Are you sure you want to exit?',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Cancel',
              style: TextStyle(color: Color(0xFFF6BD00)),
            ),
          ),
          TextButton(
            onPressed: () async {
              await AuthService.logout();
              Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
            },
            child: const Text(
              'Exit',
              style: TextStyle(color: Colors.red),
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
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(
                color: Color(0xFFF6BD00),
              ),
            )
          : Column(
              children: [
                // Profile Header
                Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Column(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: const LinearGradient(
                                    colors: [Color(0xFF42A5F5), Color(0xFFEF5350)],
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                  ),
                                ),
                                child: CircleAvatar(
                                  radius: 35,
                                  backgroundImage: AssetImage(userAvatar),
                                  backgroundColor: Colors.grey[800],
                                  onBackgroundImageError: (exception, stackTrace) {
                                    print('Error loading avatar: $exception');
                                  },
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                userName,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(width: 40),
                          _buildStatColumn('${watchListMovies.length}', 'Wish List'),
                          const SizedBox(width: 40),
                          _buildStatColumn('${historyMovies.length}', 'History'),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => EditProfilePage(
                                      userName: userName,
                                      userPhone: userPhone,
                                      userAvatar: userAvatar,
                                      onProfileUpdated: (name, phone, avatar) {
                                        setState(() {
                                          userName = name;
                                          userPhone = phone;
                                          userAvatar = avatar;
                                        });
                                      },
                                    ),
                                  ),
                                ).then((_) {
                                  _loadUserData();
                                });
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFF6BD00),
                                foregroundColor: Colors.black,
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              child: const Text(
                                'Edit Profile',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          ElevatedButton(
                            onPressed: _logout,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFEF5350),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 12,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: const Row(
                              children: [
                                Text(
                                  'Exit',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                SizedBox(width: 4),
                                Icon(Icons.exit_to_app, size: 18),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                
                Container(
                  decoration: const BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: Color(0xFF333333),
                        width: 1,
                      ),
                    ),
                  ),
                  child: TabBar(
                    controller: _tabController,
                    indicatorColor: const Color(0xFFF6BD00),
                    indicatorWeight: 3,
                    labelColor: const Color(0xFFF6BD00),
                    unselectedLabelColor: Colors.white60,
                    labelStyle: const TextStyle(
                      fontFamily: 'Roboto',
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      height: 1.2,
                      letterSpacing: 0,
                    ),
                    unselectedLabelStyle: const TextStyle(
                      fontFamily: 'Roboto',
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      height: 1.2,
                      letterSpacing: 0,
                    ),
                    tabs: const [
                      Tab(
                        icon: Icon(Icons.list),
                        text: 'Watch List',
                      ),
                      Tab(
                        icon: Icon(Icons.folder_open),
                        text: 'History',
                      ),
                    ],
                  ),
                ),
                
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildWatchListTab(),
                      _buildHistoryTab(),
                    ],
                  ),
                ),
              ],
            ),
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

  Widget _buildStatColumn(String count, String label) {
    return Column(
      children: [
        Text(
          count,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'Roboto',
            color: Colors.white70,
            fontSize: 20,
            fontWeight: FontWeight.w400,
            height: 1.2,
            letterSpacing: 0,
          ),
        ),
      ],
    );
  }

  Widget _buildWatchListTab() {
    if (isLoadingWatchList) {
      return const Center(
        child: CircularProgressIndicator(
          color: Color(0xFFF6BD00),
        ),
      );
    }

    if (watchListMovies.isEmpty) {
      return Center(
        child: Image.asset(
          'assets/images/empty_watchlist.png',
          width: 150,
          height: 150,
          errorBuilder: (context, error, stackTrace) {
            return Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                color: const Color(0xFF1A1A1A),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.movie_outlined,
                size: 60,
                color: Color(0xFFF6BD00),
              ),
            );
          },
        ),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.7,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: watchListMovies.length,
      itemBuilder: (context, index) {
        final movie = watchListMovies[index];
        return _buildMovieGridItem(movie, isWatchList: true, index: index);
      },
    );
  }

  Widget _buildHistoryTab() {
    if (isLoadingHistory) {
      return const Center(
        child: CircularProgressIndicator(
          color: Color(0xFFF6BD00),
        ),
      );
    }

    if (historyMovies.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                color: const Color(0xFF1A1A1A),
                borderRadius: BorderRadius.circular(75),
              ),
              child: const Icon(
                Icons.history,
                size: 60,
                color: Color(0xFFF6BD00),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'No viewing history yet',
              style: TextStyle(
                color: Colors.grey,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Watch movies to see them here',
              style: TextStyle(
                color: Colors.grey,
                fontSize: 14,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.7,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: historyMovies.length,
      itemBuilder: (context, index) {
        final movie = historyMovies[index];
        return _buildMovieGridItem(movie, isWatchList: false, index: index);
      },
    );
  }

  Widget _buildMovieGridItem(Movie movie, {required bool isWatchList, required int index}) {
    return GestureDetector(
      onTap: () {
        _saveToHistory(movie);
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
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Stack(
            children: [
              Image.network(
                movie.poster.isNotEmpty
                    ? movie.poster
                    : 'https://via.placeholder.com/300x430/1a1a1a/FFFFFF?text=No+Poster',
                width: double.infinity,
                height: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    color: const Color(0xFF1A1A1A),
                    child: const Center(
                      child: Icon(
                        Icons.movie_outlined,
                        color: Color(0xFFF6BD00),
                        size: 40,
                      ),
                    ),
                  );
                },
              ),
              
              Positioned(
                top: 8,
                left: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.7),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.star,
                        color: Color(0xFFF6BD00),
                        size: 14,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        movie.rating.toStringAsFixed(1),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.only(
                      bottomLeft: Radius.circular(12),
                      bottomRight: Radius.circular(12),
                    ),
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        Colors.black.withOpacity(0.9),
                        Colors.transparent,
                      ],
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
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
                      const SizedBox(height: 4),
                      Text(
                        '(${movie.year})',
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              
              if (isWatchList)
                Positioned(
                  top: 8,
                  right: 8,
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        watchListMovies.removeAt(index);
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.7),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.close,
                        color: Colors.red,
                        size: 18,
                      ),
                    ),
                  ),
                ),
            ],
          ),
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
        
        switch (index) {
          case 0:
            Navigator.pushNamedAndRemoveUntil(
              context,
              '/home',
              (route) => false,
            );
            break;
          case 1:
            Navigator.pushNamed(context, '/search');
            break;
          case 2:
            Navigator.pushNamed(context, '/browse');
            break;
          case 3:
            break;
        }
      },
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            color: isSelected ? const Color(0xFFF6BD00) : Colors.grey[600],
            size: 28,
          ),
          const SizedBox(height: 5),
          Text(
            label,
            style: TextStyle(
              color: isSelected ? const Color(0xFFF6BD00) : Colors.grey[600],
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}