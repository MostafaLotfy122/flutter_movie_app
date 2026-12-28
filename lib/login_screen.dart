import 'package:flutter/material.dart';
import '../services/firebase_auth_service.dart';
import 'forget_password_screen.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  bool passwordVisible = false;
  bool emailError = false;
  bool passwordError = false;
  bool isLoading = false;
  String selectedLanguage = 'en';

  final Map<String, Map<String, String>> texts = {
    'en': {
      'email': 'Email',
      'password': 'Password',
      'forget': 'Forget Password?',
      'login': 'Login',
      'noAccount': "Don't Have Account? ",
      'create': 'Create One',
      'or': 'OR',
      'loginGoogle': 'Login With Google',
      'emailError': 'Please enter a valid email',
      'loginError': 'Invalid email or password',
    },
    'ar': {
      'email': 'البريد الإلكتروني',
      'password': 'كلمة المرور',
      'forget': 'نسيت كلمة المرور؟',
      'login': 'تسجيل الدخول',
      'noAccount': 'ليس لديك حساب؟ ',
      'create': 'أنشئ واحدًا',
      'or': 'أو',
      'loginGoogle': 'تسجيل الدخول بواسطة جوجل',
      'emailError': 'من فضلك أدخل بريد إلكتروني صحيح',
      'loginError': 'البريد الإلكتروني أو كلمة المرور غير صحيحة',
    },
  };

  final FirebaseAuthService _auth = FirebaseAuthService();

  String getText(String key) => texts[selectedLanguage]![key]!;

  bool isValidEmail(String email) {
    return RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(email);
  }

  Future<void> loginUser() async {
    final email = emailController.text.trim();
    final password = passwordController.text.trim();

    // Reset errors
    setState(() {
      emailError = false;
      passwordError = false;
      isLoading = true;
    });

    // Validation
    if (email.isEmpty || !isValidEmail(email)) {
      setState(() {
        emailError = true;
        isLoading = false;
      });
      return;
    }

    if (password.isEmpty) {
      setState(() {
        passwordError = true;
        isLoading = false;
      });
      return;
    }

    // Attempt login with Firebase
    final user = await _auth.loginWithEmail(email, password);

    setState(() {
      isLoading = false;
    });

    if (user != null) {
      // Navigate to home screen and remove login from history so back dont return us to login
      Navigator.pushReplacementNamed(context, '/home');
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(getText('loginError')),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 19),
          child: SingleChildScrollView(
            //make it scrollable
            child: Column(
              children: [
                const SizedBox(height: 100),
                Image.asset(
                  'assets/images/movielogo.png',
                  width: 120, //height will adjust
                ),
                const SizedBox(height: 60),

                //EMAIL
                TextField(
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  onChanged: (_) {
                    setState(() {
                      emailError = false;
                    });
                  },
                  decoration: InputDecoration(
                    hintText: getText('email'),
                    prefixIcon: const Icon(Icons.email, color: Colors.white),
                    enabledBorder: OutlineInputBorder(
                      borderSide: BorderSide(
                        color: emailError
                            ? Colors.red
                            : const Color(0xFF282A28),
                        width: 1,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide: BorderSide(
                        color: emailError
                            ? Colors.red
                            : const Color(0xFFF6BD00),
                        width: 1,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    errorText: emailError ? getText('emailError') : null,
                    hintStyle: const TextStyle(color: Colors.grey),
                  ),
                  style: const TextStyle(color: Colors.white), //el user byktebo
                ),

                const SizedBox(height: 16),

                //  PASSWORD
                TextField(
                  controller: passwordController,
                  obscureText: !passwordVisible,
                  onChanged: (_) {
                    setState(() {
                      passwordError = false;
                    });
                  },
                  decoration: InputDecoration(
                    hintText: getText('password'),
                    prefixIcon: const Icon(Icons.lock, color: Colors.white),
                    suffixIcon: IconButton(
                      icon: Icon(
                        passwordVisible
                            ? Icons.visibility
                            : Icons.visibility_off,
                        color: Colors.white,
                      ),
                      onPressed: () {
                        setState(() {
                          passwordVisible = !passwordVisible;
                        });
                      },
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderSide: BorderSide(
                        color: passwordError
                            ? Colors.red
                            : const Color(0xFF282A28),
                        width: 1,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide: const BorderSide(
                        color: Color(0xFFF6BD00),
                        width: 1,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    hintStyle: const TextStyle(color: Colors.grey),
                  ),
                  style: const TextStyle(color: Colors.white),
                ),

                const SizedBox(height: 8),

                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ForgetPasswordScreen(),
                        ),
                      );
                    },
                    child: Text(
                      getText('forget'),
                      style: const TextStyle(color: Color(0xFFF6BD00)),
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                //  LOGIN BUTTON
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: isLoading
                      ? const Center(
                          child: CircularProgressIndicator(
                            color: Color(0xFFF6BD00),
                          ),
                        )
                      : ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFF6BD00),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: loginUser,
                          child: Text(
                            getText('login'),
                            style: const TextStyle(
                              color: Colors.black,
                              fontSize: 18,
                            ),
                          ),
                        ),
                ),

                const SizedBox(height: 16),

                //  CREATE ACCOUNT
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      getText('noAccount'),
                      style: const TextStyle(color: Colors.white),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const RegisterScreen(),
                          ),
                        );
                      },
                      child: Text(
                        getText('create'),
                        style: const TextStyle(color: Color(0xFFF6BD00)),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                //  OR
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        height: 1,
                        color: const Color(0xFFF6BD00),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Text(
                        getText('or'),
                        style: const TextStyle(color: Color(0xFFF6BD00)),
                      ),
                    ),
                    Expanded(
                      child: Container(
                        height: 1,
                        color: const Color(0xFFF6BD00),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                //  GOOGLE LOGIN
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFF6BD00),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () {},
                    icon: Image.asset(
                      'assets/images/logogoogle.png',
                      width: 24,
                      height: 24,
                    ),
                    label: Text(
                      getText('loginGoogle'),
                      style: const TextStyle(color: Colors.black, fontSize: 16),
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                //  LANGUAGE SWITCH
                GestureDetector(
                  onTap: () {
                    setState(() {
                      selectedLanguage = selectedLanguage == 'en' ? 'ar' : 'en';
                    });
                  },
                  child: Container(
                    width: 91,
                    height: 38,
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: const Color(0xFFF6BD00),
                        width: 2,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: selectedLanguage == 'en'
                                ? Border.all(
                                    color: const Color(0xFFF6BD00),
                                    width: 2,
                                  )
                                : null,
                          ),
                          child: Image.asset(
                            'assets/images/amercanflag.png',
                            width: 24,
                          ),
                        ),
                        Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: selectedLanguage == 'ar'
                                ? Border.all(
                                    color: const Color(0xFFF6BD00),
                                    width: 2,
                                  )
                                : null,
                          ),
                          child: Image.asset(
                            'assets/images/egyptflag.jpg',
                            width: 24,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
