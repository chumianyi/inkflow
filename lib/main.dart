import 'package:flutter/material.dart';
import 'package:dynamic_color/dynamic_color.dart';
import 'app_scope.dart';
import 'bookmarks.dart';
import 'repository.dart';
import 'settings.dart';
import 'theme.dart';
import 'screens/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final repository = NoteRepository();
  await repository.load();
  final settings = SettingsController();
  await settings.load();
  final bookmarks = BookmarkStore();
  await bookmarks.load();
  runApp(InkflowApp(
    repository: repository,
    settings: settings,
    bookmarks: bookmarks,
  ));
}

class InkflowApp extends StatefulWidget {
  final NoteRepository repository;
  final SettingsController settings;
  final BookmarkStore bookmarks;

  const InkflowApp({
    super.key,
    required this.repository,
    required this.settings,
    required this.bookmarks,
  });

  @override
  State<InkflowApp> createState() => _InkflowAppState();
}

class _InkflowAppState extends State<InkflowApp> {
  @override
  void initState() {
    super.initState();
    widget.settings.addListener(_onSettings);
  }

  void _onSettings() => setState(() {});

  @override
  void dispose() {
    widget.settings.removeListener(_onSettings);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DynamicColorBuilder(
      builder: (lightDynamic, darkDynamic) {
        final light = buildLightTheme(
          seed: widget.settings.seedColor,
          scheme: lightDynamic,
        );
        final dark = buildDarkTheme(
          seed: widget.settings.seedColor,
          scheme: darkDynamic,
        );
        return AppScope(
          repository: widget.repository,
          settings: widget.settings,
          bookmarks: widget.bookmarks,
          child: MaterialApp(
            title: 'Inkflow',
            debugShowCheckedModeBanner: false,
            theme: light,
            darkTheme: dark,
            themeMode: widget.settings.themeMode,
            home: const HomeScreen(),
          ),
        );
      },
    );
  }
}
