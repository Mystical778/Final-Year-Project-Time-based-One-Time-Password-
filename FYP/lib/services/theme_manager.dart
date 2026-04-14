import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeManager with ChangeNotifier {
  late ThemeMode _themeMode;
  late SharedPreferences _prefs;

  ThemeMode get themeMode => _themeMode;

  ThemeManager() {
    _themeMode = ThemeMode.system; // Default to system while loading
    _loadTheme();
  }

  _loadTheme() async {
    _prefs = await SharedPreferences.getInstance();
    final themeString = _prefs.getString('themeMode') ?? 'system';
    _themeMode = _getThemeModeFromString(themeString);
    notifyListeners();
  }

  ThemeMode _getThemeModeFromString(String themeString) {
    switch (themeString) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  String _getStringFromThemeMode(ThemeMode themeMode) {
    switch (themeMode) {
      case ThemeMode.light:
        return 'light';
      case ThemeMode.dark:
        return 'dark';
      default:
        return 'system';
    }
  }

  void setTheme(ThemeMode themeMode) async {
    if (themeMode == _themeMode) return;

    _themeMode = themeMode;
    await _prefs.setString('themeMode', _getStringFromThemeMode(themeMode));
    notifyListeners();
  }
}
