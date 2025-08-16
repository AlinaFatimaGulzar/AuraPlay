import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeProvider extends ChangeNotifier {
  static const String themeKey = 'selected_theme';

  ThemeData _themeData = ThemeData.light();
  String _selectedTheme = 'light';

  ThemeProvider() {
    loadTheme();
  }

  // Helper method to create MaterialColor from any Color
  static MaterialColor _createMaterialColor(Color color) {
    List strengths = <double>[.05];
    Map<int, Color> swatch = <int, Color>{};
    final int r = color.red, g = color.green, b = color.blue;

    for (int i = 1; i < 10; i++) {
      strengths.add(0.1 * i);
    }
    for (var strength in strengths) {
      final double ds = 0.5 - strength;
      swatch[(strength * 1000).round()] = Color.fromRGBO(
        r + ((ds < 0 ? r : (255 - r)) * ds).round(),
        g + ((ds < 0 ? g : (255 - g)) * ds).round(),
        b + ((ds < 0 ? b : (255 - b)) * ds).round(),
        1,
      );
    }
    return MaterialColor(color.value, swatch);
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

  // ---------- ENHANCED THEME BUILDER ----------
  static ThemeData _buildTheme({
    required Color primaryColor,
    required Color backgroundColor,
    required Color surfaceColor,
    required Color textColor,
    required Color secondaryTextColor,
    required Color onPrimaryColor,
    required bool isDark,
    Gradient? backgroundGradient,
    Color? cardColor,
    Color? dividerColor,
  }) {
    final brightness = isDark ? Brightness.dark : Brightness.light;
    final finalCardColor = cardColor ?? surfaceColor;
    final finalDividerColor = dividerColor ?? textColor.withOpacity(0.12);

    // Create explicit color scheme to prevent Material 3 from overriding colors
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: primaryColor,
      onPrimary: onPrimaryColor,
      secondary: primaryColor.withOpacity(0.7),
      onSecondary: onPrimaryColor,
      tertiary: primaryColor.withOpacity(0.5),
      onTertiary: onPrimaryColor,
      error: Colors.red.shade400,
      onError: Colors.white,
      surface: surfaceColor,
      onSurface: textColor,
      background: backgroundColor,
      onBackground: textColor,
      surfaceVariant: finalCardColor,
      onSurfaceVariant: textColor,
      outline: textColor.withOpacity(0.2),
      outlineVariant: textColor.withOpacity(0.1),
      shadow: Colors.black26,
      scrim: Colors.black54,
      inverseSurface: isDark ? Colors.grey[100]! : Colors.grey[900]!,
      onInverseSurface: isDark ? Colors.black87 : Colors.white,
      inversePrimary: isDark ? primaryColor.withOpacity(0.8) : primaryColor,
      surfaceTint: primaryColor,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: backgroundGradient != null ? Colors.transparent : backgroundColor,
      dividerColor: finalDividerColor,
      // Force primary color consistency
      primarySwatch: _createMaterialColor(primaryColor),
      primaryColor: primaryColor,

      // Enhanced text theme with better contrast
      textTheme: TextTheme(
        displayLarge: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 57),
        displayMedium: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 45),
        displaySmall: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 36),
        headlineLarge: TextStyle(color: textColor, fontWeight: FontWeight.w600, fontSize: 32),
        headlineMedium: TextStyle(color: textColor, fontWeight: FontWeight.w600, fontSize: 28),
        headlineSmall: TextStyle(color: textColor, fontWeight: FontWeight.w600, fontSize: 24),
        titleLarge: TextStyle(color: textColor, fontWeight: FontWeight.w500, fontSize: 22),
        titleMedium: TextStyle(color: textColor, fontWeight: FontWeight.w500, fontSize: 16),
        titleSmall: TextStyle(color: textColor, fontWeight: FontWeight.w500, fontSize: 14),
        bodyLarge: TextStyle(color: textColor, fontSize: 16),
        bodyMedium: TextStyle(color: textColor, fontSize: 14),
        bodySmall: TextStyle(color: secondaryTextColor, fontSize: 12),
        labelLarge: TextStyle(color: textColor, fontWeight: FontWeight.w500, fontSize: 14),
        labelMedium: TextStyle(color: textColor, fontSize: 12),
        labelSmall: TextStyle(color: secondaryTextColor, fontSize: 11),
      ),

      // AppBar theme with proper contrast
      appBarTheme: AppBarTheme(
        backgroundColor: backgroundGradient != null ? Colors.transparent : surfaceColor,
        foregroundColor: textColor,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(
          color: textColor,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
        iconTheme: IconThemeData(color: textColor, size: 24),
        actionsIconTheme: IconThemeData(color: textColor, size: 24),
      ),

      // Card theme with better visibility
      cardTheme: CardTheme(
        color: finalCardColor,
        elevation: 3,
        shadowColor: Colors.black26,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(4),
      ),

      // List tile theme
      listTileTheme: ListTileThemeData(
        textColor: textColor,
        iconColor: textColor,
        tileColor: surfaceColor,
      ),

      // Drawer theme
      drawerTheme: DrawerThemeData(
        backgroundColor: surfaceColor,
        surfaceTintColor: Colors.transparent,
      ),

      // Enhanced input decoration with better contrast
      inputDecorationTheme: InputDecorationTheme(
        hintStyle: TextStyle(color: secondaryTextColor, fontSize: 16),
        labelStyle: TextStyle(color: textColor, fontWeight: FontWeight.w500, fontSize: 16),
        helperStyle: TextStyle(color: secondaryTextColor, fontSize: 12),
        errorStyle: TextStyle(color: Colors.red.shade300, fontSize: 12),
        filled: true,
        fillColor: finalCardColor,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: primaryColor.withOpacity(0.3)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: textColor.withOpacity(0.3)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: primaryColor, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.red.shade300, width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.red.shade300, width: 2),
        ),
      ),

      // Text selection theme
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: primaryColor,
        selectionColor: primaryColor.withOpacity(0.3),
        selectionHandleColor: primaryColor,
      ),

      // Icon themes
      iconTheme: IconThemeData(color: textColor, size: 24),
      primaryIconTheme: IconThemeData(color: onPrimaryColor, size: 24),

      // Button themes with high contrast
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColor,
          foregroundColor: onPrimaryColor,
          elevation: 2,
          shadowColor: Colors.black26,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          textStyle: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: onPrimaryColor,
          ),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primaryColor,
          textStyle: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: primaryColor,
          ),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: textColor,
          side: BorderSide(color: primaryColor),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          textStyle: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: textColor,
          ),
        ),
      ),

      // Bottom navigation theme
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: surfaceColor,
        selectedItemColor: primaryColor,
        unselectedItemColor: secondaryTextColor,
        type: BottomNavigationBarType.fixed,
        elevation: 8,
        selectedLabelStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
        unselectedLabelStyle: TextStyle(fontSize: 12),
      ),

      // Dialog theme
      dialogTheme: DialogTheme(
        backgroundColor: finalCardColor,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(
          color: textColor,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
        contentTextStyle: TextStyle(
          color: textColor,
          fontSize: 14,
        ),
      ),

      // Floating Action Button theme
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: primaryColor,
        foregroundColor: onPrimaryColor,
        elevation: 6,
      ),

      // Switch theme
      switchTheme: SwitchThemeData(
        thumbColor: MaterialStateProperty.resolveWith((states) {
          if (states.contains(MaterialState.selected)) {
            return primaryColor;
          }
          return Colors.grey;
        }),
        trackColor: MaterialStateProperty.resolveWith((states) {
          if (states.contains(MaterialState.selected)) {
            return primaryColor.withOpacity(0.5);
          }
          return Colors.grey.withOpacity(0.3);
        }),
      ),

      // Extensions for gradient backgrounds
      extensions: backgroundGradient != null
          ? [GradientBackgroundExtension(gradient: backgroundGradient)]
          : [],
    );
  }

  // ---------- 25+ OPTIMIZED THEMES ----------
  static final Map<String, ThemeData> _appThemes = {
    // Default Light Theme - White & Purple with Black Text (Fixed colors)
    'light': _buildTheme(
      primaryColor: const Color(0xFF6A1B9A), // Purple - Fixed
      backgroundColor: Colors.white, // Pure white
      surfaceColor: const Color(0xFFFAF8FC), // Very light purple tint
      cardColor: Colors.white, // Pure white cards
      textColor: Colors.black87, // Black text
      secondaryTextColor: Colors.black54,
      onPrimaryColor: Colors.white, // White text on purple
      isDark: false,
      dividerColor: const Color(0xFFE1BEE7), // Light purple dividers
    ),

    // Classic Dark Theme
    'dark': _buildTheme(
      primaryColor: const Color(0xFF9C27B0), // Brighter purple for dark theme
      backgroundColor: const Color(0xFF121212),
      surfaceColor: const Color(0xFF1E1E1E),
      cardColor: const Color(0xFF2D2D2D),
      textColor: Colors.white,
      secondaryTextColor: Colors.white70,
      onPrimaryColor: Colors.white,
      isDark: true,
    ),

    // Nature-inspired themes with optimized text visibility
    'forestGreen': _buildTheme(
      primaryColor: const Color(0xFF4CAF50),
      backgroundColor: const Color(0xFF1B5E20),
      surfaceColor: const Color(0xFF2E7D32),
      cardColor: const Color(0xFF388E3C),
      textColor: Colors.white,
      secondaryTextColor: const Color(0xFFE8F5E8),
      onPrimaryColor: Colors.black87,
      isDark: true,
    ),

    'oceanBlue': _buildTheme(
      primaryColor: const Color(0xFF03DAC6),
      backgroundColor: const Color(0xFF0D47A1),
      surfaceColor: const Color(0xFF1565C0),
      cardColor: const Color(0xFF1976D2),
      textColor: Colors.white,
      secondaryTextColor: const Color(0xFFE3F2FD),
      onPrimaryColor: Colors.black87,
      isDark: true,
    ),

    'sunsetOrange': _buildTheme(
      primaryColor: const Color(0xFFFF6F00),
      backgroundColor: const Color(0xFFFFF3E0),
      surfaceColor: const Color(0xFFFFE0B2),
      cardColor: Colors.white,
      textColor: const Color(0xFF3E2723),
      secondaryTextColor: const Color(0xFF5D4037),
      onPrimaryColor: Colors.white,
      isDark: false,
    ),

    'lavenderPurple': _buildTheme(
      primaryColor: const Color(0xFFE1BEE7),
      backgroundColor: const Color(0xFF4A148C),
      surfaceColor: const Color(0xFF6A1B9A),
      cardColor: const Color(0xFF7B1FA2),
      textColor: Colors.white,
      secondaryTextColor: const Color(0xFFF3E5F5),
      onPrimaryColor: Colors.black87,
      isDark: true,
    ),

    // Modern minimalist themes
    'nordLight': _buildTheme(
      primaryColor: const Color(0xFF5E81AC),
      backgroundColor: const Color(0xFFECEFF4),
      surfaceColor: const Color(0xFFE5E9F0),
      cardColor: const Color(0xFFD8DEE9),
      textColor: const Color(0xFF2E3440),
      secondaryTextColor: const Color(0xFF4C566A),
      onPrimaryColor: Colors.white,
      isDark: false,
    ),

    'nordDark': _buildTheme(
      primaryColor: const Color(0xFF88C0D0),
      backgroundColor: const Color(0xFF2E3440),
      surfaceColor: const Color(0xFF3B4252),
      cardColor: const Color(0xFF434C5E),
      textColor: const Color(0xFFECEFF4),
      secondaryTextColor: const Color(0xFFD8DEE9),
      onPrimaryColor: Colors.black87,
      isDark: true,
    ),

    'monokai': _buildTheme(
      primaryColor: const Color(0xFFA6E22E),
      backgroundColor: const Color(0xFF272822),
      surfaceColor: const Color(0xFF3E3D32),
      cardColor: const Color(0xFF49483E),
      textColor: const Color(0xFFF8F8F2),
      secondaryTextColor: const Color(0xFF75715E),
      onPrimaryColor: Colors.black87,
      isDark: true,
    ),

    'solarizedLight': _buildTheme(
      primaryColor: const Color(0xFF268BD2),
      backgroundColor: const Color(0xFFFDF6E3),
      surfaceColor: const Color(0xFFEEE8D5),
      cardColor: Colors.white,
      textColor: const Color(0xFF586E75),
      secondaryTextColor: const Color(0xFF93A1A1),
      onPrimaryColor: Colors.white,
      isDark: false,
    ),

    // Vibrant themes with high contrast
    'neonCyan': _buildTheme(
      primaryColor: const Color(0xFF00E5FF),
      backgroundColor: const Color(0xFF0D1117),
      surfaceColor: const Color(0xFF161B22),
      cardColor: const Color(0xFF21262D),
      textColor: Colors.white,
      secondaryTextColor: const Color(0xFF7DD3FC),
      onPrimaryColor: Colors.black87,
      isDark: true,
    ),

    'hotPink': _buildTheme(
      primaryColor: const Color(0xFFFF1744),
      backgroundColor: const Color(0xFF1A0E13),
      surfaceColor: const Color(0xFF2D1B20),
      cardColor: const Color(0xFF3D1B20),
      textColor: Colors.white,
      secondaryTextColor: const Color(0xFFFFCDD2),
      onPrimaryColor: Colors.white,
      isDark: true,
    ),

    'electricBlue': _buildTheme(
      primaryColor: const Color(0xFF00B4FF),
      backgroundColor: const Color(0xFF0A0E27),
      surfaceColor: const Color(0xFF1A1D3A),
      cardColor: const Color(0xFF242B4D),
      textColor: Colors.white,
      secondaryTextColor: const Color(0xFFBBDEFB),
      onPrimaryColor: Colors.white,
      isDark: true,
    ),

    // Professional themes
    'corporateBlue': _buildTheme(
      primaryColor: const Color(0xFF1976D2),
      backgroundColor: const Color(0xFFF5F5F5),
      surfaceColor: Colors.white,
      cardColor: const Color(0xFFFAFAFA),
      textColor: const Color(0xFF212121),
      secondaryTextColor: const Color(0xFF757575),
      onPrimaryColor: Colors.white,
      isDark: false,
    ),

    'elegantGold': _buildTheme(
      primaryColor: const Color(0xFFFFD700),
      backgroundColor: const Color(0xFF263238),
      surfaceColor: const Color(0xFF37474F),
      cardColor: const Color(0xFF455A64),
      textColor: const Color(0xFFFFFDE7),
      secondaryTextColor: const Color(0xFFFFE082),
      onPrimaryColor: Colors.black87,
      isDark: true,
    ),

    'midnightBlack': _buildTheme(
      primaryColor: const Color(0xFF90CAF9),
      backgroundColor: const Color(0xFF000000),
      surfaceColor: const Color(0xFF1C1C1C),
      cardColor: const Color(0xFF2D2D2D),
      textColor: Colors.white,
      secondaryTextColor: const Color(0xFFBDBDBD),
      onPrimaryColor: Colors.black87,
      isDark: true,
    ),

    // Retro themes
    'retroWave': _buildTheme(
      primaryColor: const Color(0xFFFF0080),
      backgroundColor: const Color(0xFF0F0F23),
      surfaceColor: const Color(0xFF1A1A2E),
      cardColor: const Color(0xFF16213E),
      textColor: const Color(0xFF00FFFF),
      secondaryTextColor: const Color(0xFFFF0080),
      onPrimaryColor: Colors.white,
      isDark: true,
    ),

    'vintage': _buildTheme(
      primaryColor: const Color(0xFF8D6E63),
      backgroundColor: const Color(0xFFF5F5DC),
      surfaceColor: const Color(0xFFEFEBE9),
      cardColor: Colors.white,
      textColor: const Color(0xFF3E2723),
      secondaryTextColor: const Color(0xFF5D4037),
      onPrimaryColor: Colors.white,
      isDark: false,
    ),

    // Additional unique themes
    'cherryBlossom': _buildTheme(
      primaryColor: const Color(0xFFE91E63),
      backgroundColor: const Color(0xFFFCE4EC),
      surfaceColor: const Color(0xFFF8BBD9),
      cardColor: Colors.white,
      textColor: const Color(0xFF880E4F),
      secondaryTextColor: const Color(0xFFAD1457),
      onPrimaryColor: Colors.white,
      isDark: false,
    ),

    'mintFresh': _buildTheme(
      primaryColor: const Color(0xFF26A69A),
      backgroundColor: const Color(0xFFE0F2F1),
      surfaceColor: const Color(0xFFB2DFDB),
      cardColor: Colors.white,
      textColor: const Color(0xFF004D40),
      secondaryTextColor: const Color(0xFF00695C),
      onPrimaryColor: Colors.white,
      isDark: false,
    ),

    'deepSpace': _buildTheme(
      primaryColor: const Color(0xFF7C4DFF),
      backgroundColor: const Color(0xFF0A0A0A),
      surfaceColor: const Color(0xFF1A1A1A),
      cardColor: const Color(0xFF2A2A2A),
      textColor: const Color(0xFFE8EAF6),
      secondaryTextColor: const Color(0xFFC5CAE9),
      onPrimaryColor: Colors.white,
      isDark: true,
    ),

    // Gradient themes with fixed text visibility
    'galaxyPurple': _buildTheme(
      primaryColor: const Color(0xFFE1BEE7),
      backgroundColor: Colors.transparent,
      surfaceColor: Colors.white.withOpacity(0.1),
      cardColor: Colors.white.withOpacity(0.15),
      textColor: Colors.white,
      secondaryTextColor: const Color(0xFFE1BEE7),
      onPrimaryColor: Colors.black87,
      isDark: true,
      backgroundGradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF1A0033), Color(0xFF330066), Color(0xFF4A0080)],
      ),
    ),

    'tropicalSunset': _buildTheme(
      primaryColor: const Color(0xFFFFFFFF),
      backgroundColor: Colors.transparent,
      surfaceColor: Colors.black.withOpacity(0.1),
      cardColor: Colors.black.withOpacity(0.15),
      textColor: Colors.white,
      secondaryTextColor: const Color(0xFFFFE0B2),
      onPrimaryColor: Colors.black87,
      isDark: true,
      backgroundGradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFF6B35), Color(0xFFF7931E), Color(0xFFFFD23F)],
      ),
    ),

    'oceanDepth': _buildTheme(
      primaryColor: const Color(0xFF80DEEA),
      backgroundColor: Colors.transparent,
      surfaceColor: Colors.white.withOpacity(0.1),
      cardColor: Colors.white.withOpacity(0.15),
      textColor: Colors.white,
      secondaryTextColor: const Color(0xFFB2EBF2),
      onPrimaryColor: Colors.black87,
      isDark: true,
      backgroundGradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF006064), Color(0xFF00838F), Color(0xFF0097A7)],
      ),
    ),

    'emeraldForest': _buildTheme(
      primaryColor: const Color(0xFFA5D6A7),
      backgroundColor: Colors.transparent,
      surfaceColor: Colors.white.withOpacity(0.1),
      cardColor: Colors.white.withOpacity(0.15),
      textColor: Colors.white,
      secondaryTextColor: const Color(0xFFC8E6C9),
      onPrimaryColor: Colors.black87,
      isDark: true,
      backgroundGradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF1B5E20), Color(0xFF2E7D32), Color(0xFF388E3C)],
      ),
    ),

    'rosegoldGradient': _buildTheme(
      primaryColor: const Color(0xFFFFFFFF),
      backgroundColor: Colors.transparent,
      surfaceColor: Colors.black.withOpacity(0.1),
      cardColor: Colors.black.withOpacity(0.15),
      textColor: Colors.white,
      secondaryTextColor: const Color(0xFFFFCCBC),
      onPrimaryColor: Colors.black87,
      isDark: true,
      backgroundGradient: const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [Color(0xFFE91E63), Color(0xFFFF6F00), Color(0xFFFFD700)],
      ),
    ),

    'arcticAurora': _buildTheme(
      primaryColor: const Color(0xFF80CBC4),
      backgroundColor: Colors.transparent,
      surfaceColor: Colors.white.withOpacity(0.1),
      cardColor: Colors.white.withOpacity(0.15),
      textColor: Colors.white,
      secondaryTextColor: const Color(0xFFB2DFDB),
      onPrimaryColor: Colors.black87,
      isDark: true,
      backgroundGradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF004D40), Color(0xFF00695C), Color(0xFF26A69A)],
      ),
    ),
  };

  static Map<String, ThemeData> get appThemes => _appThemes;

  ThemeData _getThemeFromName(String name) {
    return _appThemes[name] ?? _appThemes['light']!;
  }

  // Helper method to get theme category for better organization
  static String getThemeCategory(String themeName) {
    const categories = {
      'Classic': ['light', 'dark'],
      'Nature': ['forestGreen', 'oceanBlue', 'sunsetOrange', 'lavenderPurple', 'cherryBlossom', 'mintFresh'],
      'Minimalist': ['nordLight', 'nordDark', 'monokai', 'solarizedLight'],
      'Vibrant': ['neonCyan', 'hotPink', 'electricBlue', 'deepSpace'],
      'Professional': ['corporateBlue', 'elegantGold', 'midnightBlack'],
      'Retro': ['retroWave', 'vintage'],
      'Gradient': ['galaxyPurple', 'tropicalSunset', 'oceanDepth', 'emeraldForest', 'rosegoldGradient', 'arcticAurora'],
    };

    for (final entry in categories.entries) {
      if (entry.value.contains(themeName)) {
        return entry.key;
      }
    }
    return 'Other';
  }

  // Helper method to check if theme has gradient
  static bool isGradientTheme(String themeName) {
    return getThemeCategory(themeName) == 'Gradient';
  }

  // Get all theme names organized by category
  static Map<String, List<String>> getThemesByCategory() {
    const categories = {
      'Classic': ['light', 'dark'],
      'Nature': ['forestGreen', 'oceanBlue', 'sunsetOrange', 'lavenderPurple', 'cherryBlossom', 'mintFresh'],
      'Minimalist': ['nordLight', 'nordDark', 'monokai', 'solarizedLight'],
      'Vibrant': ['neonCyan', 'hotPink', 'electricBlue', 'deepSpace'],
      'Professional': ['corporateBlue', 'elegantGold', 'midnightBlack'],
      'Retro': ['retroWave', 'vintage'],
      'Gradient': ['galaxyPurple', 'tropicalSunset', 'oceanDepth', 'emeraldForest', 'rosegoldGradient', 'arcticAurora'],
    };
    return categories;
  }
}

// ---------- GRADIENT EXTENSION ----------
class GradientBackgroundExtension extends ThemeExtension<GradientBackgroundExtension> {
  final Gradient gradient;

  const GradientBackgroundExtension({required this.gradient});

  @override
  ThemeExtension<GradientBackgroundExtension> copyWith({Gradient? gradient}) {
    return GradientBackgroundExtension(gradient: gradient ?? this.gradient);
  }

  @override
  ThemeExtension<GradientBackgroundExtension> lerp(
      ThemeExtension<GradientBackgroundExtension>? other,
      double t) {
    if (other is! GradientBackgroundExtension) return this;
    return GradientBackgroundExtension(gradient: other.gradient);
  }
}

// ---------- GRADIENT SCAFFOLD WIDGET ----------
// Use this widget to wrap your screens that need gradient backgrounds
class GradientScaffold extends StatelessWidget {
  final Widget body;
  final PreferredSizeWidget? appBar;
  final Widget? drawer;
  final Widget? bottomNavigationBar;
  final Widget? floatingActionButton;
  final Widget? endDrawer;
  final bool? resizeToAvoidBottomInset;

  const GradientScaffold({
    super.key,
    required this.body,
    this.appBar,
    this.drawer,
    this.bottomNavigationBar,
    this.floatingActionButton,
    this.endDrawer,
    this.resizeToAvoidBottomInset,
  });

  @override
  Widget build(BuildContext context) {
    final gradientExtension = Theme.of(context).extension<GradientBackgroundExtension>();

    if (gradientExtension != null) {
      return Container(
        decoration: BoxDecoration(gradient: gradientExtension.gradient),
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: appBar,
          body: body,
          drawer: drawer,
          endDrawer: endDrawer,
          bottomNavigationBar: bottomNavigationBar,
          floatingActionButton: floatingActionButton,
          resizeToAvoidBottomInset: resizeToAvoidBottomInset,
        ),
      );
    }

    return Scaffold(
      appBar: appBar,
      body: body,
      drawer: drawer,
      endDrawer: endDrawer,
      bottomNavigationBar: bottomNavigationBar,
      floatingActionButton: floatingActionButton,
      resizeToAvoidBottomInset: resizeToAvoidBottomInset,
    );
  }
}