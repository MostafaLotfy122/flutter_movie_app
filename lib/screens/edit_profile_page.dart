import 'package:flutter/material.dart';
import '../services/firebase_auth_service.dart'; // Firebase authentication logic
import '../services/auth_service.dart'; // Local storage + logout

class EditProfilePage extends StatefulWidget {
  // Data coming from login screen
  final String userName;
  final String userPhone;
  final String userAvatar;
  final Function(String, String, String) onProfileUpdated;

  const EditProfilePage({
    super.key,
    required this.userName,
    required this.userPhone,
    required this.userAvatar,
    required this.onProfileUpdated,
  });

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  // Controllers = bayezhar el 7agat el adema(name + phone)
  late TextEditingController nameController;
  late TextEditingController phoneController;
  int selectedAvatarIndex = 0;  // Tracks which avatar is currently selected (0 → 8)

  // Avatar images
  final List<String> avatarImages =
  List.generate(9, (index) => 'assets/images/avatar_${index + 1}.png');

  // INIT STATE: runs once screen opne the old info tezhar
  @override
  void initState() {
    super.initState();
    // Pre-fill text fields with user data
    nameController = TextEditingController(text: widget.userName);
    phoneController = TextEditingController(text: widget.userPhone);

    // Extract avatar number from the stored path
    try {
      final avatarName = widget.userAvatar.split('/').last;// assets/images/avatar_5.png to ["assets", "images", "avatar_5.png"]
      if (avatarName.startsWith('avatar_') && avatarName.endsWith('.png')) {
        //bayshel avatar wa bay5aly number bas
        final numberStr =
        avatarName.replaceAll('avatar_', '').replaceAll('.png', ''); 
        //law mesh number yeraga3 null
        final number = int.tryParse(numberStr);
        if (number != null && number >= 1 && number <= 9) {
          selectedAvatarIndex = number - 1; //change num to index 1 -> 0
        }
      }
    } catch (e) {// If anything wrong go to default avatar
      print('Error parsing avatar: $e');
      selectedAvatarIndex = 0;
    }
  }

  @override
  // CLEAN memory if not saved
  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    super.dispose();
  }

// Avatar Picker (BOTTOM SHEET UI)
  void _pickAvatar() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true, // allows large height
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.7, // Bottom sheet height = 70% of screen
        decoration: const BoxDecoration(
          color: Color(0xFF1A1A1A),
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
        ),
        child: Column(
          children: [
            const SizedBox(height: 20),
            const Text(
              'Pick Avatar',
              style: TextStyle(
                color: Color(0xFFFDB827),
                fontSize: 20,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 20),
            Expanded(
              child: GridView.builder(
                padding:
                const EdgeInsets.symmetric(horizontal: 20, vertical: 10),

                // 3 avatars per row
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 20,
                  crossAxisSpacing: 20,
                  childAspectRatio: 1,
                ),
                itemCount: avatarImages.length,
                itemBuilder: (context, index) {
                  return GestureDetector(
                    onTap: () {
                      // When user selects avatar → update
                      setState(() {
                        selectedAvatarIndex = index;
                      });
                      // Close bottom sheet after select direct
                      Navigator.pop(context);
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all( //make border when select the avatar
                          color: selectedAvatarIndex == index
                              ? const Color(0xFFFDB827)
                              : Colors.transparent,
                          width: 3,
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(13),
                        child: Image.asset(
                          avatarImages[index],
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Container(
                              decoration: BoxDecoration(
                                color: _getAvatarColor(index),
                                borderRadius: BorderRadius.circular(13),
                              ),
                              
                            );
                          },
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 30),
            //// DONE BUTTON
            Padding(
              padding:
              const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFDB827),
                  foregroundColor: Colors.black,
                  minimumSize: const Size(double.infinity, 50),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Done',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

// law el sora mesh mawgoda yezhar el color 3ala 7asab el index
  Color _getAvatarColor(int index) {
    final colors = [
      const Color(0xFFFF6B6B),
      const Color(0xFF4ECDC4),
      const Color(0xFFFFA500),
      const Color(0xFF95E1D3),
      const Color(0xFFFF5722),
      const Color(0xFF42A5F5),
      const Color(0xFFFDB827),
      const Color(0xFFEF5350),
      const Color(0xFF9C27B0),
    ];
    return colors[index % colors.length];
  }

  // RESET PASSWORD (FIREBASE AUTH)
  void _resetPassword() async {
    final FirebaseAuthService auth = FirebaseAuthService();
    final email = auth.getCurrentUserEmail(); // get current logged-in user email

    if (email == null) {
      // user not logged in
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not find your email. Please log in again.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Show loading spinner
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(color: Color(0xFFFDB827)),
      ),
    );

    final success = await auth.sendPasswordResetEmail(email); // send password reset email

    // Close loading
    Navigator.pop(context);

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Password reset email sent to $email'),
          backgroundColor: Colors.green,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to send reset email. Please try again.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // DELETE ACCOUNT 
  void _deleteAccount() {
    final passwordController = TextEditingController();// write password before delete
    bool isDeleting = false; //if true so deleting account

// Show a popup dialog to confirm account deletion
    showDialog(
      context: context,
      barrierDismissible: false,//mayenfa3sh lama ados bara ya2felha lazem cancel
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF2A2A2A),

          // TITLE 
          title: const Text(
            'Delete Account',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),

          //  CONTENT in dialog
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'This action cannot be undone.\nPlease enter your password to confirm.',
                style: TextStyle(color: Colors.white70, fontSize: 14),
              ),
              const SizedBox(height: 16),
              
              // to enter password
              TextField(
                controller: passwordController,
                obscureText: true, //3ashan el password maybansh
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Enter your password',
                  hintStyle: const TextStyle(color: Colors.white38),
                  prefixIcon:
                  const Icon(Icons.lock, color: Colors.white54),
                  filled: true,
                  fillColor: const Color(0xFF1A1A1A),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ],
          ),

           // ACTION BUTTONS 
          actions: [
            // Cancel button — disabled while deleting
            TextButton(
              onPressed:
              isDeleting ? null : () => Navigator.pop(context),
              child: const Text(
                'Cancel',
                style:
                TextStyle(color: Color(0xFFFDB827), fontSize: 16),
              ),
            ),
            // Delete button — shows spinner while deleting
            TextButton(
              onPressed: isDeleting
                  ? null
                  : () async {
                final password =
                passwordController.text.trim();

                // Check password not empty
                if (password.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content:
                      Text('Please enter your password'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                // Show loading inside dialog
                setDialogState(() => isDeleting = true);

                // Call Firebase delete
                final FirebaseAuthService auth =
                FirebaseAuthService();
                final success =
                await auth.deleteUserAccount(password);

                // SUCCESS
                if (success) {
                  // Also clear local storage
                  await AuthService.logout();

                  // Close dialog
                  Navigator.pop(context);

                  // Go to login after delete
                  Navigator.pushNamedAndRemoveUntil(
                    context,
                    '/login',
                        (route) => false,
                  );

                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content:
                      Text('Account deleted successfully'),
                      backgroundColor: Colors.green,
                    ),
                  );
                } else {
                  // FAILURE so stop loading
                  setDialogState(() => isDeleting = false);

                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                          'Wrong password. Please try again.'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              },
              // BUTTON design
              child: isDeleting
                  ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  color: Color(0xFFEF5350),
                  strokeWidth: 2,
                ),
              )
                  : const Text(
                'Delete',
                style: TextStyle(
                  color: Color(0xFFEF5350),
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── UPDATE DATA ──────────────────────────────────────────────────────────
  void _updateData() async {
    // GET USER INPUT
    final newName = nameController.text.trim();
    final newPhone = phoneController.text.trim();
    final newAvatar = avatarImages[selectedAvatarIndex];

// check if name is empty → we don't allow empty name
    if (newName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Name cannot be empty'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

 // MAIN LOGIC
    try {
      final FirebaseAuthService auth = FirebaseAuthService();
      final userId = auth.getCurrentUserId();// get current logged-in user ID from Firebase

      // Update in Firebase 
      if (userId != null) {
        final firebaseSuccess = await auth.updateUserData(userId, {
          'name': newName,
          'phone': newPhone,
          'avatar': newAvatar,
        });

       // IF FIREBASE SUCCESS
        if (firebaseSuccess) {
          // TUPDATE LOCAL STORAGE
          await AuthService.saveUserData(
            name: newName,
            phone: newPhone,
            avatar: newAvatar,
          );

          // send updated data back to profile screen
          widget.onProfileUpdated(newName, newPhone, newAvatar);

            // SHOW SUCCESS MESSAGE after updating
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Profile updated successfully'),
              backgroundColor: Color(0xFF4CAF50),
              duration: Duration(seconds: 1),
            ),
          );

          Navigator.pop(context);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to update profile'),
              backgroundColor: Colors.red,
            ),
          );
        }
      } else {
        // USER NOT LOGGED IN
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('User session expired. Please log in again.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) { // ANY UNEXPECTED ERROR
      print('Error updating profile: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('An error occurred. Please try again.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // BUILD ui screen
  @override
  Widget build(BuildContext context) {
    return Scaffold( // to build main screen structure
      backgroundColor: const Color(0xFF1A1A1A),

      // APP BAR (TOP HEADER)
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A1A1A),
        elevation: 0, // Remove bottom shadow

          // Back button // Arrow icon
        leading: IconButton( 
          icon: const Icon(Icons.arrow_back, color: Color(0xFFFDB827)), 
          onPressed: () => Navigator.pop(context), // Return to previous screen
        ),

        // Page title
        title: const Text(
          'Update Profile',
          style: TextStyle(
            color: Colors.white70,
            fontSize: 18,
            fontWeight: FontWeight.w400,
          ),
        ),
      ),

      // PAGE BODY
      body: LayoutBuilder(
        builder: (context, constraints) { // Gives us available screen size
          return SingleChildScrollView(
            child: ConstrainedBox( // Allows scrolling if content becomes larger than screen
              constraints: BoxConstraints(
                minHeight: constraints.maxHeight, // Make content at least as tall as screen
              ),
              child: IntrinsicHeight(
                child: Padding( // Allow Expanded widget to work correctly
                  padding: const EdgeInsets.all(20.0), // Outer spacing around content
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [ 
                      // TOP SPACING
                      const SizedBox(height: 20), 

                      // AVATAR SECTION TITLE
                      const Text(
                        'Pick Avatar',
                        style: TextStyle(
                          color: Color(0xFFFDB827),
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 20),

                      // CURRENT SELECTED AVATAR
                      GestureDetector(
                        onTap: _pickAvatar,
                        child: Container(
                          width: 120,
                          height: 120,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle, // Circular avatar frame
                            border: Border.all(
                              color: const Color(0xFFFDB827),
                              width: 3,
                            ),
                          ),
                          child: ClipOval(
                            child: Image.asset( // Make image circular
                              avatarImages[selectedAvatarIndex], // Display currently selected avatar
                              fit: BoxFit.cover,

                              // If image fails to load
                              errorBuilder: (context, error, stackTrace) {
                                return Container(
                                  decoration: BoxDecoration(

                                    // Use fallback color
                                    color: _getAvatarColor(
                                        selectedAvatarIndex),
                                  ),
                                  child: const Center(
                                    child: Icon(
                                      Icons.person,
                                      size: 50,
                                      color: Colors.white,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),

                      // Change Avatar
                      TextButton(
                        onPressed: _pickAvatar, // Open avatar picker bottom sheet
                        child: const Text(
                          'Change Avatar',
                          style: TextStyle(
                            color: Color(0xFFFDB827),
                            fontSize: 14,
                          ),
                        ),
                      ),
                      const SizedBox(height: 40),

                      // Name Field
                      Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFF2A2A2A),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: TextField(
                          controller: nameController, // Control name
                          style: const TextStyle(
                              color: Colors.white, fontSize: 16),
                          decoration: const InputDecoration(

                            // Name icon
                            prefixIcon: Icon(Icons.person,
                                color: Color(0xFFFDB827)),
                            hintText: 'Enter your name',
                            hintStyle:
                            TextStyle(color: Colors.white54),
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(
                                horizontal: 16, vertical: 16),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Phone Field
                      Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFF2A2A2A),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: TextField(
                          controller: phoneController,
                          keyboardType: TextInputType.phone, // Open numeric phone keyboard
                          style: const TextStyle(
                              color: Colors.white, fontSize: 16),
                          decoration: const InputDecoration(
                            // Phone icon
                            prefixIcon: Icon(Icons.phone,
                                color: Color(0xFFFDB827)),
                            hintText: 'Enter phone number',
                            hintStyle:
                            TextStyle(color: Colors.white54),
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(
                                horizontal: 16, vertical: 16),
                          ),
                        ),
                      ),
                      const SizedBox(height: 30),

                      // Reset Password Button
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                          onPressed: _resetPassword, // Send reset password email
                          child: const Text(
                            'Reset Password',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 14,
                              decoration: TextDecoration.underline,
                              decorationColor: Colors.white70,
                            ),
                          ),
                        ),
                      ),

                      // Space to push buttons
                      Expanded(child: Container()),

                      // Delete Account Button
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _deleteAccount, // Open delete account dialog
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF2A2A2A),
                            foregroundColor: const Color(0xFFEF5350),
                            padding: const EdgeInsets.symmetric(
                                vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: const BorderSide(
                                  color: Color(0xFFEF5350), width: 1),
                            ),
                          ),
                          child: const Text(
                            'Delete Account',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Update Data Button
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _updateData, // Save updated data
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFFDB827),
                            foregroundColor: Colors.black,
                            padding: const EdgeInsets.symmetric(
                                vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'Update Data',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 40), // Bottom spacing
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}