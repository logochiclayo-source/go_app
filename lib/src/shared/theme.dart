import 'package:flutter/material.dart';
import 'constants.dart';

ThemeData buildGoTheme({bool dark = false}) {
  final seed = GoColors.primary;

  final colorScheme = ColorScheme.fromSeed(
    seedColor: seed,
    brightness: dark ? Brightness.dark : Brightness.light,
  );

  final base = ThemeData(
    useMaterial3: true,
    colorScheme: colorScheme,
    // Tipografía base (Roboto por defecto en Android)
    textTheme: _textTheme(dark),
    // Botones elevados y llenos coherentes
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: colorScheme.primary,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: colorScheme.outlineVariant),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: colorScheme.primary, width: 2),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: dark ? Colors.grey.shade800 : Colors.grey.shade900,
      contentTextStyle: const TextStyle(color: Colors.white),
      actionTextColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    ),
    appBarTheme: AppBarTheme(
      elevation: 0,
      centerTitle: false,
      backgroundColor: colorScheme.surface,
      foregroundColor: colorScheme.onSurface,
      titleTextStyle: _textTheme(dark).titleLarge,
    ),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      labelStyle: TextStyle(
        color: dark ? Colors.white : GoColors.textDark,
        fontWeight: FontWeight.w600,
      ),
    ),
    dividerTheme: DividerThemeData(
      color: dark ? Colors.white12 : Colors.black12,
      thickness: 1,
      space: 24,
    ),
    // Densidad ligera para listas en equipos con pantalla pequeña (A12)
    visualDensity: VisualDensity.adaptivePlatformDensity,
  );

  return base;
}

TextTheme _textTheme(bool dark) {
  final c = dark ? Colors.white : GoColors.textDark;
  return TextTheme(
    displayLarge: TextStyle(color: c),
    displayMedium: TextStyle(color: c),
    displaySmall: TextStyle(color: c),
    headlineLarge: TextStyle(color: c),
    headlineMedium: TextStyle(color: c),
    headlineSmall: TextStyle(color: c),
    titleLarge: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: c),
    titleMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: c),
    titleSmall: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c),
    bodyLarge: TextStyle(fontSize: 16, color: c),
    bodyMedium: TextStyle(fontSize: 14, color: c),
    bodySmall: TextStyle(fontSize: 12, color: c.withOpacity(.85)),
    labelLarge: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c),
    labelMedium: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: c),
    labelSmall: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: c.withOpacity(.9)),
  );
}