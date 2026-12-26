import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/theme/app_theme.dart';
import 'features/telemetry/telemetry_app.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();
  AppTheme _theme = AppTheme.standard;
  bool _themeChanged = false;
  Future<void> _save = Future.value();

  @override
  void initState() {
    super.initState();
    _loadTheme();
  }

  Future<void> _loadTheme() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final name = prefs.getString('appearance.theme');
      if (!mounted || _themeChanged) return;
      setState(() {
        _theme = AppTheme.fromStorage(name);
      });
    } catch (error) {
      _showSettingsError('load', error);
    }
  }

  void _selectTheme(AppTheme theme) {
    setState(() {
      _themeChanged = true;
      _theme = theme;
    });
    _save = _save.then((_) async {
      try {
        final prefs = await SharedPreferences.getInstance();
        if (!await prefs.setString('appearance.theme', theme.name)) {
          throw StateError('Preference was not saved');
        }
      } catch (error) {
        _showSettingsError('save', error);
      }
    });
  }

  void _showSettingsError(String action, Object error) {
    if (!mounted) return;
    _messengerKey.currentState?.showSnackBar(
      SnackBar(content: Text('Could not $action theme preference: $error')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ThemeSelection(
      selected: _theme,
      onChanged: _selectTheme,
      child: MaterialApp(
        title: 'SC_DROID',
        debugShowCheckedModeBanner: false,
        scaffoldMessengerKey: _messengerKey,
        theme: buildAppTheme(_theme),
        builder: (context, child) => CockpitCrtOverlay(
          enabled: _theme != AppTheme.standard,
          child: child!,
        ),
        home: const TelemetryApp(),
      ),
    );
  }
}
