import 'package:flutter/material.dart';
import 'login_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _controller = PageController();
  int currentIndex = 0;

  final List<Map<String, String>> pages = [
    {
      "image": "assets/images/Movies Posters Group.png",
      "title": "Find Your Next\nFavorite Movie Here",
      "desc":
      "Get access to a huge library of movies\nfrom all genres. You will surely like it.",
      "button": "Explore Now"
    },
    {
      "image": "assets/images/ironman.jpg",
      "title": "Discover Movies",
      "desc":
      "Explore a vast collection of movies in all\ngenres and formats. Find your next\nfavorite film with ease.",
      "button": "Next"
    },
    {
      "image": "assets/images/heimer.jpg",
      "title": "Explore All Genres",
      "desc":
      "Discover movies from every genre in all\navailable qualities. Find something new\nand exciting to watch every day.",
      "button": "Next"
    },
    {
      "image": "assets/images/xl.jpg",
      "title": "Create Watchlists",
      "desc":
      "Save movies to your watchlist to keep\ntrack of what you want to watch next.\nEnjoy films in various qualities.",
      "button": "Next"
    },
    {
      "image": "assets/images/ff.jpg",
      "title": "Rate, Review, and Learn",
      "desc":
      "Share your thoughts on movies you've\nwatched. Discover new films based on\nratings and reviews.",
      "button": "Next"
    },
    {
      "image": "assets/images/sammendes.jpg",
      "title": "Start Watching Now",
      "desc": "",
      "button": "Finish"
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xff0E0E0E),
      body: PageView.builder(
        controller: _controller,
        itemCount: pages.length,
        onPageChanged: (i) => setState(() => currentIndex = i),
        itemBuilder: (_, i) => _buildPage(pages[i], i),
      ),
    );
  }

  Widget _buildPage(Map<String, String> page, int index) {
    // ONBOARDING 1 
    if (index == 0) {
      return Stack(
        children: [
          SizedBox.expand(
            child: Image.asset(
              page["image"]!,
              fit: BoxFit.cover,
            ),
          ),

          // Dark gradient
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  Colors.black54,
                  Colors.black,
                ],
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  page["title"]!,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  page["desc"]!,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.85),
                    fontSize: 14,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 24),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xffF5C518),
                      foregroundColor: Colors.black,
                      padding:
                      const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () {
                      _controller.nextPage(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.ease,
                      );
                    },
                    child: Text(page["button"]!),
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return Stack(
      children: [
        SizedBox.expand(
          child: Image.asset(
            page["image"]!,
            fit: BoxFit.cover,
          ),
        ),
        Container(color: Colors.black.withOpacity(0)),

        Align(
          alignment: Alignment.bottomCenter,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 32),
            decoration: const BoxDecoration(
              color: Color(0xFF121212),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(40),
                topRight: Radius.circular(40),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  page["title"]!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  page["desc"]!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.8),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 24),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xffF5C518),
                      foregroundColor: Colors.black,
                      padding:
                      const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: () {
                      if (currentIndex < pages.length - 1) {
                        _controller.nextPage(
                          duration:
                          const Duration(milliseconds: 300),
                          curve: Curves.ease,
                        );
                      } else {
                        // Navigate to LoginScreen when Finish is clicked
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const LoginScreen(),
                          ),
                        );
                      }
                    },
                    child: Text(page["button"]!),
                  ),
                ),

                const SizedBox(height: 12),

                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(
                        color: Color(0xFFF6BD00),
                        width: 2,
                      ),
                      foregroundColor:
                      const Color(0xFFF6BD00),
                    ),
                    onPressed: () {
                      _controller.previousPage(
                        duration:
                        const Duration(milliseconds: 300),
                        curve: Curves.ease,
                      );
                    },
                    child: const Text("Back"),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}