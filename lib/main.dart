import 'package:acs_ui/settings/acs_theme.dart';
import 'package:acs_ui/settings/l10n.dart';
import 'package:acs_ui/screens/area_refresh.dart';
import 'package:acs_ui/screens/screen_partition.dart';
import 'package:acs_ui/settings/theme_settings.dart';
import 'package:acs_ui/state/users.dart';
import 'package:material_ui/material_ui.dart';
import 'package:logging/logging.dart';

final Logger _logger = Logger('Main');

// Logging of the app, like SLF4J + logback in the server: each file has its own Logger with a
// name (the class or module), and the level of the root logger decides what is shown:
//   Level.ALL / Level.FINE: everything, also each time a screen asks the server for its area
//   Level.INFO: the actions of the user and their results (default)
//   Level.WARNING: only the problems
//   Level.OFF: nothing
void _setupLogging() {
  Logger.root.level = Level.INFO;
  Logger.root.onRecord.listen((LogRecord record) {
    final String time = record.time.toIso8601String().substring(11, 19); // HH:mm:ss
    debugPrint('$time ${record.level.name.padRight(7)} ${record.loggerName} - '
        '${record.message}');
  });
}

// Nothing is saved between executions: every run of the demo starts the same way, as user
// Ana, with the real time, in English, light mode, and without favorites, recent elements
// or custom names
void main() {
  _setupLogging();
  _logger.info("Starting the app as ${CurrentUser.instance.user.name}");
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    // rebuilt when the language changes: the new locale makes all the widgets that use tr()
    // and the Material widgets (back button, menus...) be rebuilt in the new language.
    // And also when the light / dark mode changes
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[AppLanguage.instance, ThemeSettings.instance]),
      builder: (BuildContext context, Widget? child) => MaterialApp(
      locale: AppLanguage.instance.locale,
      supportedLocales: <Locale>[for (final String code in appLanguages.keys) Locale(code)],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      debugShowCheckedModeBanner: false,
      // removes the debug banner that hides the home button
      title: 'ACS',
      // monochrome theme of the Figma prototype, and its inverted version (acs_theme.dart)
      theme: acsTheme(Brightness.light),
      darkTheme: acsTheme(Brightness.dark),
      themeMode: ThemeSettings.instance.mode, // light, dark or system
      home: const ScreenPartition(id: "building"),
      // tells each screen when it's visible again, to refresh it (area_refresh.dart)
      navigatorObservers: <NavigatorObserver>[routeObserver],
      ),
    );
  }
}
