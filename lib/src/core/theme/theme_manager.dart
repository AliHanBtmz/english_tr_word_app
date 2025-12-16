import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeManager extends ValueNotifier<ThemeMode> {
  ThemeManager._() : super(ThemeMode.light);
  static final ThemeManager instance = ThemeManager._();

  static const _themeKey = 'theme_mode';

  Future<void> init() async {
    final sp = await SharedPreferences.getInstance();
    final savedTheme = sp.getString(_themeKey);
    if (savedTheme != null) {
      value = savedTheme == 'dark' ? ThemeMode.dark : ThemeMode.light;
    }
  }

  Future<void> toggleTheme() async {
    value = value == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
    final sp = await SharedPreferences.getInstance();
    await sp.setString(_themeKey, value == ThemeMode.dark ? 'dark' : 'light');
  }
}
