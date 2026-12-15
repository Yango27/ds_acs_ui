import 'package:material_ui/material_ui.dart';
import 'package:logging/logging.dart';

final Logger _logger = Logger('ThemeSettings');

// Light / dark mode chosen by the user: light (the default) or dark.
// MaterialApp listens to it and changes its themeMode
class ThemeSettings extends ChangeNotifier {
  static final ThemeSettings instance = ThemeSettings._();

  ThemeSettings._();

  ThemeMode _mode = ThemeMode.light;

  ThemeMode get mode => _mode;

  void setMode(ThemeMode mode) {
    if (mode == _mode) {
      return;
    }
    _mode = mode;
    _logger.info("Theme mode: ${mode.name}");
    notifyListeners(); // MaterialApp changes its themeMode, all the app is redrawn
  }
}
