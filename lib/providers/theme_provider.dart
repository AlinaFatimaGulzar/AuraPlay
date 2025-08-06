import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeProvider extends ChangeNotifier {
  static const String themeKey = 'selected_theme';

  ThemeData _themeData = ThemeData.light();
  String _selectedTheme = 'light';

  ThemeProvider() {
    loadTheme();
  }

  ThemeData get themeData => _themeData;
  String get selectedTheme => _selectedTheme;

  Future<void> loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    _selectedTheme = prefs.getString(themeKey) ?? 'light';
    _themeData = _getThemeFromName(_selectedTheme);
    notifyListeners();
  }

  void setTheme(String themeName) async {
    _selectedTheme = themeName;
    _themeData = _getThemeFromName(themeName);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(themeKey, themeName);
  }

  static final Map<String, ThemeData> _appThemes = {
    'light': ThemeData.light().copyWith(
      textTheme: const TextTheme(
        bodyMedium: TextStyle(color: Colors.black),
      ),
    ),
    'dark': ThemeData.dark().copyWith(
      scaffoldBackgroundColor: Colors.black,
      colorScheme: const ColorScheme.dark().copyWith(secondary: Colors.purpleAccent),
      textTheme: const TextTheme(bodyMedium: TextStyle(color: Colors.white)),
    ),
    'neon': ThemeData.dark().copyWith(
      scaffoldBackgroundColor: Colors.black,
      colorScheme: const ColorScheme.dark().copyWith(secondary: Colors.cyanAccent),
      textTheme: const TextTheme(bodyMedium: TextStyle(color: Colors.cyanAccent)),
    ),
    'glass': ThemeData.light().copyWith(
      scaffoldBackgroundColor: Colors.white.withOpacity(0.2),
      cardColor: Colors.white.withOpacity(0.3),
      textTheme: const TextTheme(bodyMedium: TextStyle(color: Colors.black)),
    ),
    'gradient': ThemeData(
      primarySwatch: Colors.deepPurple,
      scaffoldBackgroundColor: Colors.deepPurple.shade100,
      textTheme: const TextTheme(bodyMedium: TextStyle(color: Colors.black)),
    ),
    'animated': ThemeData.dark().copyWith(
      scaffoldBackgroundColor: Colors.black,
      colorScheme: const ColorScheme.dark().copyWith(secondary: Colors.pinkAccent),
      textTheme: const TextTheme(bodyMedium: TextStyle(color: Colors.white)),
    ),
    'oceanic': ThemeData.dark().copyWith(
      scaffoldBackgroundColor: const Color(0xFF0F2027),
      colorScheme: const ColorScheme.dark().copyWith(secondary: Color(0xFF00CED1)),
      textTheme: const TextTheme(bodyMedium: TextStyle(color: Colors.white)),
    ),
    'sunset': ThemeData.light().copyWith(
      scaffoldBackgroundColor: const Color(0xFFFFE0B2),
      colorScheme: const ColorScheme.light().copyWith(secondary: Color(0xFFFF8A65)),
      textTheme: const TextTheme(bodyMedium: TextStyle(color: Colors.black)),
    ),
    'forest': ThemeData.light().copyWith(
      scaffoldBackgroundColor: const Color(0xFFE8F5E9),
      colorScheme: const ColorScheme.light().copyWith(secondary: Color(0xFF81C784)),
      textTheme: const TextTheme(bodyMedium: TextStyle(color: Colors.black)),
    ),
    'cyberpunk': ThemeData.dark().copyWith(
      scaffoldBackgroundColor: const Color(0xFF1B1B2F),
      colorScheme: const ColorScheme.dark().copyWith(secondary: Color(0xFF08D9D6)),
      textTheme: const TextTheme(bodyMedium: TextStyle(color: Colors.white)),
    ),
    'minimal': ThemeData.light().copyWith(
      scaffoldBackgroundColor: const Color(0xFFF4F4F4),
      colorScheme: const ColorScheme.light().copyWith(
        primary: Colors.black,
        secondary: Colors.grey,
      ),
      textTheme: const TextTheme(bodyMedium: TextStyle(color: Colors.black)),
    ),
    'blush': ThemeData.light().copyWith(
      scaffoldBackgroundColor: const Color(0xFFFFF1F3),
      colorScheme: const ColorScheme.light().copyWith(secondary: Color(0xFFFCD5CE)),
      textTheme: const TextTheme(bodyMedium: TextStyle(color: Colors.black)),
    ),
    'mocha': ThemeData.dark().copyWith(
      scaffoldBackgroundColor: const Color(0xFF3E2723),
      colorScheme: const ColorScheme.dark().copyWith(secondary: Color(0xFFD7CCC8)),
      textTheme: const TextTheme(bodyMedium: TextStyle(color: Colors.white)),
    ),
    'pastel': ThemeData.light().copyWith(
      scaffoldBackgroundColor: const Color(0xFFE0F7FA),
      colorScheme: const ColorScheme.light().copyWith(secondary: Color(0xFFB2EBF2)),
      textTheme: const TextTheme(bodyMedium: TextStyle(color: Colors.black)),
    ),

    // NEW UNIQUE THEMES ✅
    '3dShadow': ThemeData.dark().copyWith(
      scaffoldBackgroundColor: const Color(0xFF1C1C1E),
      cardColor: const Color(0xFF2A2A2D),
      colorScheme: const ColorScheme.dark().copyWith(secondary: Colors.tealAccent),
      textTheme: const TextTheme(bodyMedium: TextStyle(color: Colors.white)),
    ),
    'auroraGlow': ThemeData.dark().copyWith(
      scaffoldBackgroundColor: const Color(0xFF0F0C29),
      colorScheme: const ColorScheme.dark().copyWith(secondary: Color(0xFF00C9FF)),
      textTheme: const TextTheme(bodyMedium: TextStyle(color: Colors.white)),
    ),
    'glassNeon': ThemeData.dark().copyWith(
      scaffoldBackgroundColor: Colors.black.withOpacity(0.6),
      cardColor: Colors.white.withOpacity(0.1),
      textTheme: const TextTheme(bodyMedium: TextStyle(color: Colors.cyanAccent)),
    ),
    'retroTerminal': ThemeData.dark().copyWith(
      scaffoldBackgroundColor: const Color(0xFF000000),
      colorScheme: const ColorScheme.dark().copyWith(secondary: Color(0xFF00FF00)),
      textTheme: const TextTheme(bodyMedium: TextStyle(color: Color(0xFF00FF00))),
    ),
  };

  static Map<String, ThemeData> get appThemes => _appThemes;

  ThemeData _getThemeFromName(String name) {
    return _appThemes[name] ?? ThemeData.light();
  }
}
