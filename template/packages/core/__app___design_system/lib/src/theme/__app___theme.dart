import 'package:material_ui/material_ui.dart';
import 'package:__app___design_system/src/tokens/__app___colors.dart';
import 'package:__app___design_system/src/tokens/__app___radius.dart';
import 'package:__app___design_system/src/tokens/__app___spacing.dart';

/// Thème Material de __DISPLAY_NAME__, construit sur les tokens.
abstract final class __App__Theme {
  /// Rôles Material alimentés par les couleurs de la charte.
  static const ColorScheme colorScheme = ColorScheme(
    brightness: Brightness.light,
    primary: __App__Colors.primary,
    onPrimary: __App__Colors.onPrimary,
    secondary: __App__Colors.secondary,
    onSecondary: __App__Colors.onPrimary,
    error: __App__Colors.danger,
    onError: __App__Colors.onPrimary,
    surface: __App__Colors.surface,
    onSurface: __App__Colors.ink,
    onSurfaceVariant: __App__Colors.inkMuted,
    outline: __App__Colors.border,
    outlineVariant: __App__Colors.border,
  );

  /// Le thème clair de l'app.
  static ThemeData light() {
    final arrondi = BorderRadius.circular(__App__Radius.md);
    return ThemeData(
      colorScheme: colorScheme,
      scaffoldBackgroundColor: __App__Colors.background,
      appBarTheme: const AppBarTheme(
        backgroundColor: __App__Colors.background,
        foregroundColor: __App__Colors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: __App__Colors.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: __App__Spacing.md,
          vertical: __App__Spacing.md,
        ),
        border: OutlineInputBorder(borderRadius: arrondi),
        enabledBorder: OutlineInputBorder(
          borderRadius: arrondi,
          borderSide: const BorderSide(color: __App__Colors.border),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(borderRadius: arrondi),
        ),
      ),
    );
  }
}
