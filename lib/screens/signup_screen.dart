import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import '../providers/theme_provider.dart';
import 'home_screen.dart';
import 'login_screen.dart';
import '../utils/firebase_utils.dart'; // <-- ✅ Added import

class SignupScreen extends StatefulWidget {
  @override
  _SignupScreenState createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController(); // ✅ Name controller
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    FirebaseUtils.ensureInitialized();
  }

  Future<void> _signup() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      UserCredential userCredential = await _auth.createUserWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );

      // ✅ Set displayName after signup
      await userCredential.user!.updateDisplayName(_nameController.text.trim());
      await userCredential.user!.reload(); // Refresh user
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => HomeScreen()));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Signup failed: ${e.toString()}")),
      );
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
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Center(
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  Text("Sign Up", style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: titleColor)),
                  const SizedBox(height: 30),
                  _buildInputField(_nameController, "Name", Icons.person, false, inputColor, useGlass), // ✅ Name field
                  const SizedBox(height: 20),
                  _buildInputField(_emailController, "Email", Icons.email, false, inputColor, useGlass),
                  const SizedBox(height: 20),
                  _buildInputField(_passwordController, "Password", Icons.lock, true, inputColor, useGlass),
                  const SizedBox(height: 30),
                  ElevatedButton(
                    onPressed: _isLoading ? null : _signup,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(context).primaryColor,
                      padding: const EdgeInsets.symmetric(horizontal: 60, vertical: 14),
                    ),
                    child: _isLoading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text("Sign Up", style: TextStyle(color: Colors.white)),
                  ),
                  const SizedBox(height: 20),
                  TextButton(
                    onPressed: () {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (_) => LoginScreen()),
                      );
                    },
                    child: Text("Already have an account? Login", style: TextStyle(color: titleColor)),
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
            validator: (value) =>
            value == null || value.isEmpty ? '$label is required' : null,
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
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        ),
        validator: (value) =>
        value == null || value.isEmpty ? '$label is required' : null,
      ),
    );
  }
}
