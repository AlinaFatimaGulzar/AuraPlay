import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../providers/theme_provider.dart';
import 'home_screen.dart';
import 'signup_screen.dart';

class LoginScreen extends StatefulWidget {
  @override
  _LoginScreenState createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _isLoading = false;

  /// ✅ Initialize Firebase if not already initialized
  Future<void> initializeFirebase() async {
    try {
      await Firebase.initializeApp();
    } catch (e) {
      debugPrint("Firebase already initialized or error: $e");
    }
  }

  /// ✅ Save user to Firestore with proper name
  Future<void> saveUserToFirestore(User user) async {
    final docRef = FirebaseFirestore.instance.collection('users').doc(user.uid);
    final snapshot = await docRef.get();

    if (!snapshot.exists) {
      String email = user.email ?? '';
      String name = user.displayName ?? email.split('@').first;

      await docRef.set({
        'uid': user.uid,
        'email': email,
        'name': name,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      await initializeFirebase();

      final email = _emailController.text.trim();
      final password = _passwordController.text.trim();

      final emailRegex = RegExp(r"^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$");
      if (!emailRegex.hasMatch(email)) {
        throw FirebaseAuthException(code: "invalid-email", message: "Enter a valid email address.");
      }

      UserCredential result = await _auth.signInWithEmailAndPassword(email: email, password: password);

      /// ✅ Save to Firestore if not already saved
      await saveUserToFirestore(result.user!);

      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => HomeScreen()));
    } on FirebaseAuthException catch (e) {
      String error = "Login failed";
      if (e.code == 'invalid-email') {
        error = "Enter a valid email address.";
      } else if (e.code == 'user-not-found') {
        error = "No account found with this email.";
      } else if (e.code == 'wrong-password') {
        error = "Incorrect password.";
      } else {
        error = e.message ?? "An error occurred.";
      }

      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Login failed: ${e.toString()}")));
    }

    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final selectedTheme = themeProvider.selectedTheme;

    BoxDecoration background;
    Color inputColor = Colors.white;
    bool useGlass = false;
    Color titleColor = Colors.black;

    switch (selectedTheme) {
      case 'gradient':
        background = BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.deepPurple.shade700, Colors.purple.shade300],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        );
        titleColor = Colors.white;
        break;
      case 'glass':
        background = BoxDecoration(color: Colors.white.withOpacity(0.2));
        useGlass = true;
        titleColor = Colors.white;
        break;
      case 'neon':
        background = BoxDecoration(color: Colors.black);
        titleColor = Colors.cyanAccent;
        break;
      default:
        background = BoxDecoration(color: Theme.of(context).scaffoldBackgroundColor);
        titleColor = Theme.of(context).textTheme.bodyLarge?.color ?? Colors.black;
    }

    return Scaffold(
      body: Container(
        decoration: background,
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Image.asset(
                      'assets/login.png',
                      height: 300,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(height: 30),
                  Text("Login", style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: titleColor)),
                  const SizedBox(height: 30),
                  _buildInputField(_emailController, "Email", Icons.email, false, inputColor, useGlass),
                  const SizedBox(height: 20),
                  _buildInputField(_passwordController, "Password", Icons.lock, true, inputColor, useGlass),
                  const SizedBox(height: 30),
                  ElevatedButton(
                    onPressed: _isLoading ? null : _login,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(context).primaryColor,
                      padding: const EdgeInsets.symmetric(horizontal: 60, vertical: 14),
                    ),
                    child: _isLoading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text("Login", style: TextStyle(color: Colors.white)),
                  ),
                  const SizedBox(height: 20),
                  TextButton(
                    onPressed: () {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (_) => SignupScreen()),
                      );
                    },
                    child: Text("Don't have an account? Sign Up", style: TextStyle(color: titleColor)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInputField(
      TextEditingController controller,
      String label,
      IconData icon,
      bool isPassword,
      Color fillColor,
      bool glass,
      ) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: glass
          ? BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          color: Colors.white.withOpacity(0.1),
          child: TextFormField(
            controller: controller,
            obscureText: isPassword,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: label,
              hintStyle: const TextStyle(color: Colors.white70),
              prefixIcon: Icon(icon, color: Colors.white70),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            ),
            validator: (value) => value == null || value.isEmpty ? '$label is required' : null,
          ),
        ),
      )
          : TextFormField(
        controller: controller,
        obscureText: isPassword,
        decoration: InputDecoration(
          hintText: label,
          prefixIcon: Icon(icon),
          filled: true,
          fillColor: fillColor,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        ),
        validator: (value) => value == null || value.isEmpty ? '$label is required' : null,
      ),
    );
  }
}
