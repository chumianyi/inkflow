import 'package:flutter/material.dart';

/// Material You 预设主题色（seed 色）。
const List<({String name, int value})> kSeedColors = [
  (name: '紫罗兰', value: 0xFF6750A4),
  (name: '鸢尾', value: 0xFF8B7CF6),
  (name: '海洋蓝', value: 0xFF3B82F6),
  (name: '青绿', value: 0xFF06B6D4),
  (name: '翡翠', value: 0xFF10B981),
  (name: '橄榄', value: 0xFF4CAF50),
  (name: '琥珀', value: 0xFFF59E0B),
  (name: '珊瑚', value: 0xFFF97316),
  (name: '玫瑰', value: 0xFFEC4899),
  (name: '莓果', value: 0xFFE11D48),
];

/// 笔记本可选配色（Material 色板）。
const List<({String name, int value})> kNotebookColors = [
  (name: '紫罗兰', value: 0xFF6750A4),
  (name: '蓝', value: 0xFF1E88E5),
  (name: '青', value: 0xFF00ACC1),
  (name: '绿', value: 0xFF43A047),
  (name: '黄', value: 0xFFF9A825),
  (name: '橙', value: 0xFFFB8C00),
  (name: '红', value: 0xFFE53935),
  (name: '粉', value: 0xFFD81B60),
  (name: '棕', value: 0xFF6D4C41),
  (name: '灰', value: 0xFF546E7A),
];

ThemeData buildLightTheme({int seed = 0xFF6750A4, ColorScheme? scheme}) {
  final effective = scheme ?? ColorScheme.fromSeed(seedColor: Color(seed));
  return _base(effective, Brightness.light);
}

ThemeData buildDarkTheme({int seed = 0xFF6750A4, ColorScheme? scheme}) {
  final effective = scheme ??
      ColorScheme.fromSeed(seedColor: Color(seed), brightness: Brightness.dark);
  return _base(effective, Brightness.dark);
}

ThemeData _base(ColorScheme scheme, Brightness brightness) {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    brightness: brightness,
  );
  return base.copyWith(
    scaffoldBackgroundColor: scheme.surface,
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: scheme.onSurface,
        fontSize: 22,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.3,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: scheme.surfaceContainer,
      indicatorColor: scheme.secondaryContainer,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: scheme.surfaceContainerLow,
      indicatorColor: scheme.secondaryContainer,
    ),
    drawerTheme: DrawerThemeData(
      backgroundColor: scheme.surfaceContainerLow,
      surfaceTintColor: Colors.transparent,
    ),
    cardTheme: CardThemeData(
      color: scheme.surfaceContainerLow,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surfaceContainerHighest,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    ),
    dividerTheme: DividerThemeData(
      color: scheme.outlineVariant.withValues(alpha: 0.5),
      thickness: 0.8,
      space: 1,
    ),
  );
}
