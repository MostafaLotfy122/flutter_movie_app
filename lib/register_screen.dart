import 'package:flutter/material.dart';
import 'dart:math';
import '../services/auth_service.dart';
import '../models/user.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  bool hidePassword = true;
  bool hideConfirmPassword = true;
  int selectedAvatarIndex = 1;
  final Random _random = Random();

  //  generate unique user ID
  String generateUserId() {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final randomNumber = _random.nextInt(1000000);
    return 'user_${timestamp}_$randomNumber';
  }

  final List<String> avatarImages = [
    "assets/images/gamer1.png",
    "assets/images/gamer2.png",
    "assets/images/gamer3.png",
  ];

  // Controllers
  final TextEditingController nameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController confirmPasswordController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();

  // Error flags and messages
  bool nameError = false;
  bool emailError = false;
  bool passwordError = false;
  bool confirmPasswordError = false;
  bool phoneError = false;
  String emailErrorMessage = '';
  String passwordErrorMessage = '';
  bool isLoading = false;

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    phoneController.dispose();
    super.dispose();
  }

  Widget _buildInput({
    required String hint,
    required IconData icon,
    bool isPassword = false,
    bool hideText = false,
    VoidCallback? toggle,
    TextInputType keyboardType = TextInputType.text,
    TextEditingController? controller,
    bool hasError = false,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: isPassword ? hideText : false,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(
          color: hasError ? Colors.red.withOpacity(0.7) : Colors.white70,
        ),
        prefixIcon: Icon(icon, color: hasError ? Colors.red : Colors.white70),
        suffixIcon: isPassword
            ? IconButton(
                icon: Icon(
                  hideText ? Icons.visibility_off : Icons.visibility,
                  color: Colors.white54,
                ),
                onPressed: toggle,
              )
            : null,
        filled: true,
        fillColor:
            hasError ? Colors.red.withOpacity(0.1) : const Color(0xFF1C1C1C),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  bool isValidEmail(String email) {
    return RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(email);
  }

  bool isValidPhone(String phone) {
    return RegExp(r'^[0-9]{7,15}$').hasMatch(phone);
  }

  bool isValidPassword(String password) {
    return password.length >= 6;
  }

  Future<bool> checkEmailExists(String email) async {
    return await AuthService.emailExists(email);
  }

  void validateFields() async {
    setState(() {
      nameError = false;
      emailError = false;
      passwordError = false;
      confirmPasswordError = false;
      phoneError = false;
      emailErrorMessage = '';
      passwordErrorMessage = '';
    });

    final name = nameController.text.trim();
    final email = emailController.text.trim();
    final password = passwordController.text.trim();
    final confirmPassword = confirmPasswordController.text.trim();
    final phone = phoneController.text.trim();

    bool isValid = true;

    // Name validation
    if (name.isEmpty) {
      setState(() {
        nameError = true;
      });
      isValid = false;
    }

    // Email validation
    if (email.isEmpty) {
      setState(() {
        emailError = true;
        emailErrorMessage = 'Email is required';
      });
      isValid = false;
    } else if (!isValidEmail(email)) {
      setState(() {
        emailError = true;
        emailErrorMessage = 'Please enter a valid email';
      });
      isValid = false;
    } else {
      final emailExists = await checkEmailExists(email);
      if (emailExists) {
        setState(() {
          emailError = true;
          emailErrorMessage = 'Email already registered';
        });
        isValid = false;
      }
    }

    // Password validation
    if (password.isEmpty) {
      setState(() {
        passwordError = true;
        passwordErrorMessage = 'Password is required';
      });
      isValid = false;
    } else if (!isValidPassword(password)) {
      setState(() {
        passwordError = true;
        passwordErrorMessage = 'Password must be at least 6 characters';
      });
      isValid = false;
    }

    // Confirm password validation
    if (confirmPassword.isEmpty) {
      setState(() {
        confirmPasswordError = true;
      });
      isValid = false;
    } else if (password != confirmPassword) {
      setState(() {
        confirmPasswordError = true;
      });
      isValid = false;
    }

    // Phone validation
    if (phone.isEmpty) {
      setState(() {
        phoneError = true;
      });
      isValid = false;
    } else if (!isValidPhone(phone)) {
      setState(() {
        phoneError = true;
      });
      isValid = false;
    }

    if (isValid) {
      await registerUser();
    }
  }

  Future<void> registerUser() async {
    setState(() {
      isLoading = true;
    });

    final user = User(
      id: generateUserId(),
      name: nameController.text.trim(),
      email: emailController.text.trim(),
      password: passwordController.text.trim(),
      phone: phoneController.text.trim(),
      avatar: avatarImages[selectedAvatarIndex],
      createdAt: DateTime.now(),
    );

    final success = await AuthService.registerUser(user);

    setState(() {
      isLoading = false;
    });

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Account created successfully!"),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 2),
        ),
      );
      
      // Wait for 2 seconds then go back to login screen
      await Future.delayed(const Duration(seconds: 2));
      
      // Clear form and go back to login
      nameController.clear();
      emailController.clear();
      passwordController.clear();
      confirmPasswordController.clear();
      phoneController.clear();
      
      // Navigate back to login screen
      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Registration failed. Email may already exist."),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xff0E0E0E),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xffF5C518)),
          onPressed: () => Navigator.pop(context),
        ),
        centerTitle: true,
        title: const Text(
          "Register",
          style: TextStyle(
            color: Color(0xffF5C518),
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          children: [
            const SizedBox(height: 16),

            // Avatar Row
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(avatarImages.length, (index) {
                double radius = (index == selectedAvatarIndex) ? 40 : 26;
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      selectedAvatarIndex = index;
                    });
                  },
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 8),
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: index == selectedAvatarIndex
                            ? const Color(0xffF5C518)
                            : Colors.transparent,
                        width: 2,
                      ),
                    ),
                    child: CircleAvatar(
                      radius: radius,
                      backgroundImage: AssetImage(avatarImages[index]),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 8),
            const Text(
              "Avatar",
              style: TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 24),

            // Name Input
            _buildInput(
              hint: "Name",
              icon: Icons.person,
              controller: nameController,
              hasError: nameError,
            ),
            if (nameError)
              const Padding(
                padding: EdgeInsets.only(left: 12, top: 4),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    "Name is required",
                    style: TextStyle(color: Colors.red, fontSize: 12),
                  ),
                ),
              ),
            const SizedBox(height: 12),

            // Email Input
            _buildInput(
              hint: "Email",
              icon: Icons.email,
              keyboardType: TextInputType.emailAddress,
              controller: emailController,
              hasError: emailError,
            ),
            if (emailError && emailErrorMessage.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(left: 12, top: 4),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    emailErrorMessage,
                    style: const TextStyle(color: Colors.red, fontSize: 12),
                  ),
                ),
              ),
            const SizedBox(height: 12),

            // Password Input
            _buildInput(
              hint: "Password",
              icon: Icons.lock,
              isPassword: true,
              hideText: hidePassword,
              toggle: () => setState(() => hidePassword = !hidePassword),
              controller: passwordController,
              hasError: passwordError,
            ),
            if (passwordError && passwordErrorMessage.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(left: 12, top: 4),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    passwordErrorMessage,
                    style: const TextStyle(color: Colors.red, fontSize: 12),
                  ),
                ),
              ),
            const SizedBox(height: 12),

            // Confirm Password Input
            _buildInput(
              hint: "Confirm Password",
              icon: Icons.lock,
              isPassword: true,
              hideText: hideConfirmPassword,
              toggle: () =>
                  setState(() => hideConfirmPassword = !hideConfirmPassword),
              controller: confirmPasswordController,
              hasError: confirmPasswordError,
            ),
            if (confirmPasswordError)
              const Padding(
                padding: EdgeInsets.only(left: 12, top: 4),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    "Passwords do not match",
                    style: TextStyle(color: Colors.red, fontSize: 12),
                  ),
                ),
              ),
            const SizedBox(height: 12),

            // Phone Input
            _buildInput(
              hint: "Phone Number",
              icon: Icons.phone,
              keyboardType: TextInputType.phone,
              controller: phoneController,
              hasError: phoneError,
            ),
            if (phoneError)
              const Padding(
                padding: EdgeInsets.only(left: 12, top: 4),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    "Please enter a valid phone number (7-15 digits)",
                    style: TextStyle(color: Colors.red, fontSize: 12),
                  ),
                ),
              ),
            const SizedBox(height: 24),

            // Create Account Button
            SizedBox(
              width: double.infinity,
              child: isLoading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: Color(0xffF5C518),
                      ),
                    )
                  : ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xffF5C518),
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: validateFields,
                      child: const Text(
                        "Create Account",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
            ),

            const SizedBox(height: 16),

            // Login Link
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  "Already Have Account ? ",
                  style: TextStyle(color: Colors.white60),
                ),
                GestureDetector(
                  onTap: () {
                    Navigator.pop(context);
                  },
                  child: const Text(
                    "Login",
                    style: TextStyle(
                      color: Color(0xffF5C518),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Language Icons
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircleAvatar(
                  radius: 14,
                  backgroundImage: AssetImage("assets/images/amercanflag.png"),
                ),
                const SizedBox(width: 12),
                CircleAvatar(
                  radius: 14,
                  backgroundImage: AssetImage("assets/images/egyptflag.jpg"),
                ),
              ],
            ),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}