import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum ReadingMode { preview, ebook }

class SettingsController extends ChangeNotifier {
  ThemeMode _themeMode = ThemeMode.system;
  int _seedColor = 0xFF6750A4;
  ReadingMode _readingMode = ReadingMode.preview;

  ThemeMode get themeMode => _themeMode;
  int get seedColor => _seedColor;
  ReadingMode get readingMode => _readingMode;

  static const _kThemeMode = 'inkflow_theme_mode';
  static const _kSeed = 'inkflow_seed';
  static const _kReadingMode = 'inkflow_reading_mode';

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final tm = prefs.getString(_kThemeMode);
    _themeMode = switch (tm) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    _seedColor = prefs.getInt(_kSeed) ?? 0xFF6750A4;
    final rm = prefs.getString(_kReadingMode);
    _readingMode = rm == 'ebook' ? ReadingMode.ebook : ReadingMode.preview;
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kThemeMode,
      switch (mode) {
        ThemeMode.light => 'light',
        ThemeMode.dark => 'dark',
        ThemeMode.system => 'system',
      },
    );
  }

  Future<void> setSeedColor(int seed) async {
    _seedColor = seed;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kSeed, seed);
  }

  Future<void> setReadingMode(ReadingMode mode) async {
    _readingMode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kReadingMode,
      mode == ReadingMode.ebook ? 'ebook' : 'preview',
    );
  }
}
