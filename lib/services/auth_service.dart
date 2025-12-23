import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user.dart';

class AuthService {
  static const String _usersKey = 'users';
  static const String _currentUserKey = 'currentUser';

  // Save user to shared preferences
  static Future<bool> registerUser(User user) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Get existing users
      final usersJson = prefs.getString(_usersKey);
      List<User> users = [];
      
      if (usersJson != null && usersJson.isNotEmpty) {
        final List<dynamic> usersList = json.decode(usersJson);
        users = usersList.map((userJson) => User.fromJson(userJson)).toList();
        
        // Check if email already exists
        if (users.any((existingUser) => existingUser.email == user.email)) {
          return false; // Email already registered
        }
      }
      
      // Add new user
      users.add(user);
      
      // Save updated users list
      final updatedUsersJson = json.encode(
        users.map((user) => user.toJson()).toList()
      );
      
      await prefs.setString(_usersKey, updatedUsersJson);
      
      return true;
    } catch (e) {
      print('Error registering user: $e');
      return false;
    }
  }

  // Login user
  static Future<bool> loginUser(String email, String password) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final usersJson = prefs.getString(_usersKey);
      
      if (usersJson == null || usersJson.isEmpty) {
        return false; // No users registered
      }
      
      final List<dynamic> usersList = json.decode(usersJson);
      final List<User> users = usersList.map((userJson) => User.fromJson(userJson)).toList();
      
      // Find user by email and password
      final user = users.firstWhere(
        (user) => user.email == email && user.password == password,
        orElse: () => User(
          id: '',
          name: '',
          email: '',
          password: '',
          phone: '',
          avatar: '',
          createdAt: DateTime.now(),
        ),
      );
      
      if (user.id.isEmpty) {
        return false; // User not found
      }
      
      // Save current user
      await prefs.setString(_currentUserKey, json.encode(user.toJson()));
      
      return true;
    } catch (e) {
      print('Error logging in: $e');
      return false;
    }
  }

  // Get current logged in user
  static Future<User?> getCurrentUser() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userJson = prefs.getString(_currentUserKey);
      
      if (userJson == null || userJson.isEmpty) {
        return null;
      }
      
      return User.fromJson(json.decode(userJson));
    } catch (e) {
      print('Error getting current user: $e');
      return null;
    }
  }

  // Logout user
  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_currentUserKey);
  }

  // Check if user is logged in
  static Future<bool> isLoggedIn() async {
    final user = await getCurrentUser();
    return user != null;
  }

  // Check if email exists
  static Future<bool> emailExists(String email) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final usersJson = prefs.getString(_usersKey);
      
      if (usersJson == null || usersJson.isEmpty) {
        return false;
      }
      
      final List<dynamic> usersList = json.decode(usersJson);
      final List<User> users = usersList.map((userJson) => User.fromJson(userJson)).toList();
      
      return users.any((user) => user.email == email);
    } catch (e) {
      print('Error checking email: $e');
      return false;
    }
  }

  // Get all users (for testing)
  static Future<List<User>> getAllUsers() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final usersJson = prefs.getString(_usersKey);
      
      if (usersJson == null || usersJson.isEmpty) {
        return [];
      }
      
      final List<dynamic> usersList = json.decode(usersJson);
      return usersList.map((userJson) => User.fromJson(userJson)).toList();
    } catch (e) {
      print('Error getting all users: $e');
      return [];
    }
  }

  // Update user data
  static Future<bool> saveUserData({
    required String name,
    required String phone,
    required String avatar,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final currentUserJson = prefs.getString(_currentUserKey);
      
      if (currentUserJson != null) {
        final userMap = json.decode(currentUserJson);
        final currentUser = User.fromJson(userMap);
        
        // Update user data
        final updatedUser = User(
          id: currentUser.id,
          name: name,
          email: currentUser.email,
          password: currentUser.password,
          phone: phone,
          avatar: avatar,
          createdAt: currentUser.createdAt,
        );
        
        await prefs.setString(_currentUserKey, json.encode(updatedUser.toJson()));
        
        final usersJson = prefs.getString(_usersKey);
        if (usersJson != null) {
          final List<dynamic> usersList = json.decode(usersJson);
          final List<User> users = usersList.map((userJson) => User.fromJson(userJson)).toList();
          
          for (int i = 0; i < users.length; i++) {
            if (users[i].id == currentUser.id) {
              users[i] = updatedUser;
              break;
            }
          }
          
          // Save updated users list
          final updatedUsersJson = json.encode(
            users.map((user) => user.toJson()).toList()
          );
          await prefs.setString(_usersKey, updatedUsersJson);
        }
        
        return true;
      }
      return false;
    } catch (e) {
      print('Error saving user data: $e');
      return false;
    }
  }
}