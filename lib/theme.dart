import 'package:flutter/material.dart';

/// Couleurs de l'app (vert forêt sur fond crème).
abstract final class AppColors {
  static const forest = Color(0xFF1F4A2C);
  static const leaf = Color(0xFF8BBF5A);
  static const mint = Color(0xFFE4EDDA);
  static const cream = Color(0xFFF8F6EF);
  static const card = Color(0xFFFFFEFA);
  static const pill = Color(0xFFF1EFE8);
  static const muted = Color(0xFF5E6A61);
  static const peach = Color(0xFFF9D3C5);
  static const onPeach = Color(0xFF7A2B1A);
  static const overdue = Color(0xFFD9703F);
}

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.forest,
    primary: AppColors.forest,
    onPrimary: Colors.white,
    primaryContainer: AppColors.mint,
    onPrimaryContainer: AppColors.forest,
    secondaryContainer: AppColors.mint,
    onSecondaryContainer: AppColors.forest,
    surface: AppColors.cream,
    onSurfaceVariant: AppColors.muted,
  );
  final base = ThemeData(colorScheme: scheme);
  final text = base.textTheme.apply(
    bodyColor: const Color(0xFF1C211D),
    displayColor: AppColors.forest,
  );
  const stadium = StadiumBorder();
  const buttonText = TextStyle(fontSize: 16, fontWeight: FontWeight.w700);

  return base.copyWith(
    scaffoldBackgroundColor: AppColors.cream,
    textTheme: text.copyWith(
      headlineLarge: text.headlineLarge?.copyWith(fontWeight: FontWeight.w800),
      headlineMedium: text.headlineMedium?.copyWith(
        fontWeight: FontWeight.w800,
      ),
      headlineSmall: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
      titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
      titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      foregroundColor: AppColors.forest,
      titleTextStyle: TextStyle(
        color: AppColors.forest,
        fontSize: 24,
        fontWeight: FontWeight.w800,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: stadium,
        minimumSize: const Size(64, 52),
        textStyle: buttonText,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: stadium,
        minimumSize: const Size(64, 52),
        foregroundColor: AppColors.forest,
        side: const BorderSide(color: AppColors.forest, width: 1.2),
        textStyle: buttonText,
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: AppColors.forest,
      foregroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.card,
      prefixIconColor: AppColors.forest,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFFD6D6CF)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFFD6D6CF)),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: const Color(0xFFF2F0E8),
      surfaceTintColor: Colors.transparent,
      indicatorColor: AppColors.mint,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? AppColors.forest
              : AppColors.muted,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: states.contains(WidgetState.selected)
              ? AppColors.forest
              : AppColors.muted,
        ),
      ),
    ),
    dialogTheme: const DialogThemeData(backgroundColor: AppColors.cream),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.cream,
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: AppColors.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}
