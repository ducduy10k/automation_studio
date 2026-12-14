import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/material.dart' as material;

/// Application design system with light and dark themes.
class AppTheme {
  AppTheme._();

  static const Color _primaryLight = Color(0xFF2563EB);
  static const Color _primaryDark = Color(0xFF3B82F6);
  static const Color _surfaceLight = Color(0xFFF8FAFC);
  static const Color _surfaceDark = Color(0xFF0F172A);
  static const Color _panelLight = Color(0xFFFFFFFF);
  static const Color _panelDark = Color(0xFF1E293B);

  static FluentThemeData get lightTheme => FluentThemeData(
        brightness: Brightness.light,
        accentColor: _primaryLight.toAccentColor(),
        scaffoldBackgroundColor: _surfaceLight,
        cardColor: _panelLight,
        typography: Typography.fromBrightness(brightness: Brightness.light),
      );

  static FluentThemeData get darkTheme => FluentThemeData(
        brightness: Brightness.dark,
        accentColor: _primaryDark.toAccentColor(),
        scaffoldBackgroundColor: _surfaceDark,
        cardColor: _panelDark,
        typography: Typography.fromBrightness(brightness: Brightness.dark),
      );

  /// Fallback Material theme for widgets that require Material context.
  static material.ThemeData get materialLight => material.ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        colorScheme: material.ColorScheme.fromSeed(
          seedColor: _primaryLight,
          brightness: Brightness.light,
        ),
      );

  static material.ThemeData get materialDark => material.ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: material.ColorScheme.fromSeed(
          seedColor: _primaryDark,
          brightness: Brightness.dark,
        ),
      );
}
