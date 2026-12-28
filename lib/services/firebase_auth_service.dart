import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class FirebaseAuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Login with email and password
  Future<User?> loginWithEmail(String email, String password) async {
    try {
      UserCredential result = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      print('Login successful: ${result.user?.email}');
      return result.user;
    } on FirebaseAuthException catch (e) {
      print('Login error: ${e.message}');
      return null;
    } catch (e) {
      print('Unexpected login error: $e');
      return null;
    }
  }

  // Register with email and password - SAVES TO FIRESTORE
  Future<User?> registerWithEmail(
    String email,
    String password,
    String name,
    String phone,
    String avatar,
  ) async {
    try {
      UserCredential result = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      // Save additional user data to Firestore
      await _firestore.collection('users').doc(result.user!.uid).set({
        'name': name,
        'email': email,
        'phone': phone,
        'avatar': avatar,
        'createdAt': FieldValue.serverTimestamp(),
        'watchHistory': [],
      });

      print('Registration successful: ${result.user?.email}');
      return result.user;
    } on FirebaseAuthException catch (e) {
      print('Registration error: ${e.message}');
      return null;
    } catch (e) {
      print('Unexpected registration error: $e');
      return null;
    }
  }

  // Send password reset email
  Future<bool> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
      print('Password reset email sent to: $email');
      return true;
    } on FirebaseAuthException catch (e) {
      print('Password reset error: ${e.message}');
      return false;
    } catch (e) {
      print('Unexpected password reset error: $e');
      return false;
    }
  }

  // Sign out
  Future<void> signOut() async {
    try {
      await _auth.signOut();
      print('User signed out successfully');
    } catch (e) {
      print('Sign out error: $e');
    }
  }

  // Get current user
  User? getCurrentUser() {
    return _auth.currentUser;
  }

  // Check if user is logged in
  bool isLoggedIn() {
    return _auth.currentUser != null;
  }

  // Get current user ID
  String? getCurrentUserId() {
    return _auth.currentUser?.uid;
  }

  // Get current user email
  String? getCurrentUserEmail() {
    return _auth.currentUser?.email;
  }

  // Stream of auth state changes
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Get user data from Firestore as map
  Future<Map<String, dynamic>?> getUserData(String userId) async {
    try {
      DocumentSnapshot doc = await _firestore
          .collection('users')
          .doc(userId)
          .get();
      if (doc.exists) {
        return doc.data() as Map<String, dynamic>;
      }
      return null;
    } catch (e) {
      print('Error getting user data: $e');
      return null;
    }
  }

  // Update user data in Firestore
  Future<bool> updateUserData(String userId, Map<String, dynamic> data) async {
    try {
      await _firestore.collection('users').doc(userId).update(data);
      print('User data updated successfully');
      return true;
    } catch (e) {
      print('Error updating user data: $e');
      return false;
    }
  }

  // Delete user account
  Future<bool> deleteUserAccount(String password) async {
    try {
      User? user = _auth.currentUser;
      if (user != null) {
        // Re-authenticate first
        AuthCredential credential = EmailAuthProvider.credential(
          email: user.email!,
          password: password,
        );
        await user.reauthenticateWithCredential(credential);

        // Delete from Firestore first
        await _firestore.collection('users').doc(user.uid).delete();

        // Then delete from Firebase Auth
        await user.delete();

        print('User account deleted successfully');
        return true;
      }
      return false;
    } on FirebaseAuthException catch (e) {
      print('Delete account error: ${e.message}');
      return false;
    } catch (e) {
      print('Unexpected delete error: $e');
      return false;
    }
  }
}
