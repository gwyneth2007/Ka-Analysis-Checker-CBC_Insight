import 'package:material_ui/material_ui.dart';

class AppColors {
  static const Color primary = Color(0xFF1A6BFF);
  static const Color ink = Color(0xFF12141C);
  static const Color background = Color(0xFFF3F5FA);
  static const Color white = Color(0xFFFFFFFF);

  static const Color blueTint = Color(0xFFE8F0FF);
  static const Color pinkTint = Color(0xFFFFECEF);
  static const Color purpleTint = Color(0xFFF1ECFF);

  static const Color green = Color(0xFF268653);
  static const Color greenTint = Color(0xFFE2F4E9);

  static const Color amber = Color(0xFF946000);
  static const Color amberTint = Color(0xFFFFF2D5);

  static const Color outline = Color(0xFFE8EAF0);
}

class AppRadii {
  static const double small = 12;
  static const double medium = 18;
  static const double card = 24;
  static const double large = 26;
  static const double pill = 50;
}

class AppTheme {
  static ThemeData get lightTheme {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: Brightness.light,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme.copyWith(
        primary: AppColors.primary,
        surface: AppColors.white,
      ),
      scaffoldBackgroundColor: AppColors.background,
      fontFamily: 'Inter',
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.ink,
        elevation: 0,
        centerTitle: false,
      ),
    );
  }

  static ThemeData get darkTheme {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: Brightness.dark,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colorScheme.surface,
      fontFamily: 'Inter',
    );
  }
}

// Double-check dialog design tokens
class DoubleCheckColors {
  static const primary = Color(0xFF1A6BFF);
  static const ink = Color(0xFF12141C);
  static const lightBlue = Color(0xFFE8F0FF);
  static const pageBackground = Color(0xFFF3F5FA);
  static const white = Color(0xFFFFFFFF);

  // Dark mode
  static const darkSurface = Color(0xFF20232B);
  static const darkCard = Color(0xFF303644);
  static const darkText = Color(0xFFF5F7FC);
  static const darkSecondary = Color(0xFFD0D5DF);
}

class DoubleCheckRadii {
  static const modal = 28.0;
  static const card = 16.0;
  static const button = 16.0;
}
