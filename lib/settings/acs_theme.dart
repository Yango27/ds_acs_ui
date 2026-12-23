import 'package:material_ui/material_ui.dart';

// Colors and theme of the app: a monochrome
// Material 3 palette (black, white and greys) where only the states have color:
//   - orange (tertiary container): open door / an area with an open door
//   - red (error container): locked
//   - solid red (error): propped, the alarm, different from everything else
//   - grey (secondary container): closed and unlocked
// The dark mode inverts the palette: dark surfaces, white main buttons, same state colors

const ColorScheme _lightScheme = ColorScheme(
  brightness: Brightness.light,
  primary: Color(0xFF000000),
  onPrimary: Color(0xFFFFFFFF),
  primaryContainer: Color(0xFF3B3B3B),
  onPrimaryContainer: Color(0xFFFFFFFF),
  secondary: Color(0xFF5E5E5E),
  onSecondary: Color(0xFFFFFFFF),
  secondaryContainer: Color(0xFFD4D4D4),
  onSecondaryContainer: Color(0xFF1B1B1B),
  tertiary: Color(0xFF825500),
  onTertiary: Color(0xFFFFFFFF),
  tertiaryContainer: Color(0xFFFFDDB4),
  onTertiaryContainer: Color(0xFF633F00),
  error: Color(0xFFBA1A1A),
  onError: Color(0xFFFFFFFF),
  errorContainer: Color(0xFFFFDAD6),
  onErrorContainer: Color(0xFF93000A),
  surface: Color(0xFFF9F9F9),
  onSurface: Color(0xFF1B1B1B),
  onSurfaceVariant: Color(0xFF474747),
  surfaceContainerLowest: Color(0xFFFFFFFF),
  surfaceContainerLow: Color(0xFFF3F3F3),
  surfaceContainer: Color(0xFFEEEEEE),
  surfaceContainerHigh: Color(0xFFE8E8E8),
  surfaceContainerHighest: Color(0xFFE2E2E2),
  outline: Color(0xFF777777),
  outlineVariant: Color(0xFFC6C6C6),
  inverseSurface: Color(0xFF303030),
  onInverseSurface: Color(0xFFF1F1F1),
  inversePrimary: Color(0xFFC6C6C6),
);

const ColorScheme _darkScheme = ColorScheme(
  brightness: Brightness.dark,
  primary: Color(0xFFFFFFFF),
  onPrimary: Color(0xFF1B1B1B),
  primaryContainer: Color(0xFFD4D4D4),
  onPrimaryContainer: Color(0xFF1B1B1B),
  secondary: Color(0xFFC6C6C6),
  onSecondary: Color(0xFF303030),
  secondaryContainer: Color(0xFF474747),
  onSecondaryContainer: Color(0xFFE2E2E2),
  tertiary: Color(0xFFFFB951),
  onTertiary: Color(0xFF452B00),
  tertiaryContainer: Color(0xFF633F00),
  onTertiaryContainer: Color(0xFFFFDDB4),
  error: Color(0xFFFFB4AB),
  onError: Color(0xFF690005),
  errorContainer: Color(0xFF93000A),
  onErrorContainer: Color(0xFFFFDAD6),
  surface: Color(0xFF131313),
  onSurface: Color(0xFFE2E2E2),
  onSurfaceVariant: Color(0xFFC6C6C6),
  surfaceContainerLowest: Color(0xFF0E0E0E),
  surfaceContainerLow: Color(0xFF1B1B1B),
  surfaceContainer: Color(0xFF1F1F1F),
  surfaceContainerHigh: Color(0xFF2A2A2A),
  surfaceContainerHighest: Color(0xFF353535),
  outline: Color(0xFF919191),
  outlineVariant: Color(0xFF474747),
  inverseSurface: Color(0xFFE2E2E2),
  onInverseSurface: Color(0xFF303030),
  inversePrimary: Color(0xFF5E5E5E),
);

const Size _buttonSize = Size(64, 48);
const TextStyle _buttonText = TextStyle(fontSize: 15, fontWeight: FontWeight.bold);

ThemeData acsTheme(Brightness brightness) {
  final ColorScheme colors = brightness == Brightness.dark ? _darkScheme : _lightScheme;
  return ThemeData(
    colorScheme: colors,
    useMaterial3: true,
    scaffoldBackgroundColor: colors.surface,
    // Buttons that stand out from the labels of the states (StateChip), which are also rounded
    // boxes with an icon and a text: bigger, with bold text and a shadow. The main one is
    // solid, the secondary one (e.g. unlock) has a thick border of the same color
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: _buttonSize,
        textStyle: _buttonText,
        elevation: 3,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: _buttonSize,
        textStyle: _buttonText,
        elevation: 3,
        shadowColor: colors.shadow, // transparent by default in the outlined buttons
        backgroundColor: colors.surfaceContainerLowest,
        foregroundColor: colors.primary,
        side: BorderSide(color: colors.primary, width: 2),
      ),
    ),
    dividerTheme: DividerThemeData(color: colors.outlineVariant, space: 1),
    // dark SnackBar (inverse surface) floating, like the notices of the prototype
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    dialogTheme: DialogThemeData(
      backgroundColor: colors.surfaceContainerHigh,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
    ),
  );
}

// Background of the header of every screen: black in light mode. In dark mode a dark grey, so
// it is still separated from the background of the screen. The text on it is always white
Color headerColor(BuildContext context) => Theme.of(context).brightness == Brightness.dark
    ? const Color(0xFF2A2A2A)
    : const Color(0xFF000000);

const Color onHeaderColor = Color(0xFFFFFFFF);

// Card with a thin border, the container used for most of the content of the prototype
// (current area, doors, groups of users...)
BoxDecoration outlinedCard(BuildContext context, {Color? color, double radius = 16}) {
  final ColorScheme colors = Theme.of(context).colorScheme;
  return BoxDecoration(
    color: color ?? colors.surfaceContainerLow,
    border: Border.all(color: colors.outline),
    borderRadius: BorderRadius.circular(radius),
  );
}
