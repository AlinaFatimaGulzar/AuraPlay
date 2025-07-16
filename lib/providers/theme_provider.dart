import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeProvider extends ChangeNotifier {
  static const String themeKey = 'selected_theme';

  late ThemeData _themeData;
  String _selectedTheme = 'dark';

  ThemeProvider() {
    loadTheme();
  }

  ThemeData get themeData => _themeData;
  String get selectedTheme => _selectedTheme;

  Future<void> loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    _selectedTheme = prefs.getString(themeKey) ?? 'dark';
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
    'dark': ThemeData.dark().copyWith(
      primaryColor: Colors.grey[900],
      scaffoldBackgroundColor: Colors.black,
      colorScheme: const ColorScheme.dark().copyWith(secondary: Colors.purpleAccent),
    ),
    'light': ThemeData.light(),
    'neon': ThemeData.dark().copyWith(
      primaryColor: Colors.black,
      scaffoldBackgroundColor: Colors.black,
      colorScheme: const ColorScheme.dark().copyWith(secondary: Colors.cyanAccent),
      appBarTheme: const AppBarTheme(color: Colors.black),
      textTheme: const TextTheme(bodyMedium: TextStyle(color: Colors.cyanAccent)),
    ),
    'glass': ThemeData.light().copyWith(
      scaffoldBackgroundColor: Colors.white.withOpacity(0.1),
      cardColor: Colors.white.withOpacity(0.05),
      appBarTheme: AppBarTheme(color: Colors.black.withOpacity(0.3)),
      textTheme: const TextTheme(bodyMedium: TextStyle(color: Colors.black87)),
    ),
    'gradient': ThemeData(
      primarySwatch: Colors.deepPurple,
      scaffoldBackgroundColor: Colors.deepPurple.shade100,
    ),
    'animated': ThemeData.dark().copyWith(
      primaryColor: Colors.deepPurpleAccent,
      scaffoldBackgroundColor: Colors.black,
      colorScheme: const ColorScheme.dark().copyWith(secondary: Colors.pinkAccent),
    ),
    // ✅ New Fully Working Custom Themes
    'oceanic': ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: const Color(0xFF0F2027),
      primaryColor: const Color(0xFF2C5364),
      colorScheme: const ColorScheme.dark().copyWith(secondary: Color(0xFF00CED1)),
      appBarTheme: const AppBarTheme(color: Color(0xFF203A43)),
    ),
    'sunset': ThemeData(
      brightness: Brightness.light,
      scaffoldBackgroundColor: const Color(0xFFFFE0B2),
      primaryColor: const Color(0xFFFF7043),
      colorScheme: const ColorScheme.light().copyWith(secondary: Color(0xFFFF8A65)),
      appBarTheme: const AppBarTheme(color: Color(0xFFFFA726)),
    ),
    'forest': ThemeData(
      brightness: Brightness.light,
      scaffoldBackgroundColor: const Color(0xFFE8F5E9),
      primaryColor: const Color(0xFF2E7D32),
      colorScheme: const ColorScheme.light().copyWith(secondary: Color(0xFF81C784)),
      appBarTheme: const AppBarTheme(color: Color(0xFF388E3C)),
    ),
    'cyberpunk': ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: const Color(0xFF1B1B2F),
      primaryColor: const Color(0xFFFF2E63),
      colorScheme: const ColorScheme.dark().copyWith(secondary: Color(0xFF08D9D6)),
      appBarTheme: const AppBarTheme(color: Color(0xFF252A34)),
    ),
    'minimal': ThemeData(
      brightness: Brightness.light,
      scaffoldBackgroundColor: const Color(0xFFF4F4F4),
      primaryColor: Colors.grey[800],
      colorScheme: ColorScheme.light(primary: Colors.grey[800]!, secondary: Colors.grey[600]!),
      appBarTheme: AppBarTheme(color: Colors.grey[100]),
    ),
  };

  static Map<String, ThemeData> get appThemes => _appThemes;

  ThemeData _getThemeFromName(String name) {
    return _appThemes[name] ?? ThemeData.light();
  }
}
