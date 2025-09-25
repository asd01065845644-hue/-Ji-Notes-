import 'package:flutter/material.dart';
import 'package:to_do_list_app/features/notes/presentation/pages/notes_page.dart';
import 'package:to_do_list_app/features/splash/presentation/splash_page.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:to_do_list_app/app/theme_controller.dart';
import 'package:to_do_list_app/theme/app_theme.dart';

class App extends StatefulWidget {
  const App({super.key});

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  ThemeMode _mode = ThemeMode.system;

  @override
  void initState() {
    super.initState();
    _loadTheme();
  }

  Future<void> _loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getString('theme_mode') ?? 'system';
    setState(() {
      _mode = _stringToMode(value);
    });
  }

  Future<void> _setTheme(ThemeMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('theme_mode', _modeToString(mode));
    setState(() {
      _mode = mode;
    });
  }

  ThemeMode _stringToMode(String v) {
    switch (v) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  String _modeToString(ThemeMode m) {
    switch (m) {
      case ThemeMode.light:
        return 'light';
      case ThemeMode.dark:
        return 'dark';
      case ThemeMode.system:
        return 'system';
    }
  }

  @override
  Widget build(BuildContext context) {
    return ThemeController(
      mode: _mode,
      setTheme: _setTheme,
      child: MaterialApp(
        title: 'Notes App',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: _mode,
        routes: {'/': (_) => SplashPage(onDone: () => const NotesPage())},
      ),
    );
  }
}
