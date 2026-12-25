import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/app_theme.dart';

enum AppThemeMode { system, light, dark, blue, green, orange }

class ThemeProvider extends ChangeNotifier {
  AppThemeMode _appThemeMode = AppThemeMode.system;
  ThemeMode _themeMode = ThemeMode.system;

  AppThemeMode get appThemeMode => _appThemeMode;
  ThemeMode get themeMode => _themeMode;

  ThemeProvider() {
    _loadTheme();
  }

  Future<void> _loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    final themeIndex = prefs.getInt('themeMode') ?? 0;
    setThemeMode(AppThemeMode.values[themeIndex]);
  }

  Future<void> setThemeMode(AppThemeMode mode) async {
    _appThemeMode = mode;
    switch (mode) {
      case AppThemeMode.system:
        _themeMode = ThemeMode.system;
        break;
      case AppThemeMode.light:
        _themeMode = ThemeMode.light;
        break;
      case AppThemeMode.dark:
        _themeMode = ThemeMode.dark;
        break;
      case AppThemeMode.blue:
      case AppThemeMode.green:
      case AppThemeMode.orange:
        _themeMode = ThemeMode.light;
        break;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('themeMode', mode.index);
    notifyListeners();
  }

  ThemeData get currentTheme {
    switch (_appThemeMode) {
      case AppThemeMode.blue:
        return AppTheme.blueTheme;
      case AppThemeMode.green:
        return AppTheme.greenTheme;
      case AppThemeMode.orange:
        return AppTheme.orangeTheme;
      case AppThemeMode.dark:
        return AppTheme.darkTheme;
      default:
        return AppTheme.lightTheme;
    }
  }

  String getThemeName(AppThemeMode mode) {
    switch (mode) {
      case AppThemeMode.system:
        return 'System';
      case AppThemeMode.light:
        return 'Light';
      case AppThemeMode.dark:
        return 'Dark';
      case AppThemeMode.blue:
        return 'Blue';
      case AppThemeMode.green:
        return 'Green';
      case AppThemeMode.orange:
        return 'Orange';
    }
  }
}
