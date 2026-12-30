import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/lembrete_service.dart';

const double kCardRadius = 20.0;
const double kInputRadius = 14.0;

const Color kBackgroundLight = Color(0xFFEDF1F2);
const Color kBackgroundDark = Color(0xFF0C1619);

const ColorScheme _colorSchemeLight = ColorScheme(
  brightness: Brightness.light,
  primary: Color(0xFF0B5566),
  onPrimary: Color(0xFFFFFFFF),
  primaryContainer: Color(0xFF0A4655),
  onPrimaryContainer: Color(0xFFFFFFFF),
  secondary: Color(0xFFD8E8EC),
  onSecondary: Color(0xFF10252E),
  secondaryContainer: Color(0xFFD8E8EC),
  onSecondaryContainer: Color(0xFF10252E),
  error: Color(0xFFB3261C),
  onError: Color(0xFFFFFFFF),
  errorContainer: Color(0xFFFFE1DE),
  onErrorContainer: Color(0xFF8E1B13),
  surface: Color(0xFFFFFFFF),
  onSurface: Color(0xFF10252E),
  onSurfaceVariant: Color(0xFF51636B),
  surfaceContainerHighest: Color(0xFFDFE7E9),
  outline: Color(0xFFA9BAC0),
  outlineVariant: Color(0xFFDCE4E7),
);

const ColorScheme _colorSchemeDark = ColorScheme(
  brightness: Brightness.dark,
  primary: Color(0xFF76C8D8),
  onPrimary: Color(0xFF06252D),
  primaryContainer: Color(0xFF0A3844),
  onPrimaryContainer: Color(0xFFFFFFFF),
  secondary: Color(0xFF173841),
  onSecondary: Color(0xFFE8EFF1),
  secondaryContainer: Color(0xFF173841),
  onSecondaryContainer: Color(0xFFE8EFF1),
  error: Color(0xFFFF9E94),
  onError: Color(0xFF06252D),
  errorContainer: Color(0xFF40201E),
  onErrorContainer: Color(0xFFFFC9C3),
  surface: Color(0xFF17252B),
  onSurface: Color(0xFFE8EFF1),
  onSurfaceVariant: Color(0xFFA3B5BC),
  surfaceContainerHighest: Color(0xFF2A3D45),
  outline: Color(0xFF4A616A),
  outlineVariant: Color(0xFF25373E),
);

/// Foreground and background colors for a reminder status, readable in both themes.
({Color foreground, Color background}) statusColors(BuildContext context, StatusLembrete status) {
  final colorScheme = Theme.of(context).colorScheme;
  final isDark = colorScheme.brightness == Brightness.dark;
  return switch (status) {
    StatusLembrete.emDia => isDark
        ? (foreground: const Color(0xFF7BD6A2), background: const Color(0xFF163626))
        : (foreground: const Color(0xFF17693A), background: const Color(0xFFDDF1E4)),
    StatusLembrete.alertaAntecipado => isDark
        ? (foreground: const Color(0xFFF6B76F), background: const Color(0xFF3A2A14))
        : (foreground: const Color(0xFF9A4A06), background: const Color(0xFFFFEBD2)),
    StatusLembrete.vencido => (
        foreground: colorScheme.error,
        background: colorScheme.errorContainer,
      ),
  };
}

ThemeData _buildTheme(ColorScheme colorScheme, Color background) {
  final base = ThemeData(
    colorScheme: colorScheme,
    useMaterial3: true,
    scaffoldBackgroundColor: background,
  );
  final bodyText = GoogleFonts.figtreeTextTheme(base.textTheme);
  final displayText = GoogleFonts.barlowSemiCondensedTextTheme(base.textTheme);
  TextStyle? display(TextStyle? style) => style?.copyWith(fontWeight: FontWeight.w600);

  OutlineInputBorder inputBorder(Color color, double width) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(kInputRadius),
        borderSide: BorderSide(color: color, width: width),
      );
  final buttonShape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(16));
  final buttonText = bodyText.titleMedium?.copyWith(fontWeight: FontWeight.w700);

  return base.copyWith(
    textTheme: bodyText.copyWith(
      displayLarge: display(displayText.displayLarge),
      displayMedium: display(displayText.displayMedium),
      displaySmall: display(displayText.displaySmall),
      headlineLarge: display(displayText.headlineLarge),
      headlineMedium: display(displayText.headlineMedium),
      headlineSmall: display(displayText.headlineSmall),
      titleLarge: display(displayText.titleLarge),
      titleMedium: bodyText.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      titleSmall: bodyText.titleSmall?.copyWith(fontWeight: FontWeight.w600),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: background,
      foregroundColor: colorScheme.onSurface,
      scrolledUnderElevation: 0,
    ),
    cardTheme: CardThemeData(
      color: colorScheme.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kCardRadius)),
    ),
    dividerTheme: DividerThemeData(color: colorScheme.outlineVariant, space: 1, thickness: 1),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: colorScheme.surface,
      border: inputBorder(colorScheme.outline, 1.5),
      enabledBorder: inputBorder(colorScheme.outline, 1.5),
      focusedBorder: inputBorder(colorScheme.primary, 2),
      errorBorder: inputBorder(colorScheme.error, 1.5),
      focusedErrorBorder: inputBorder(colorScheme.error, 2),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
        shape: buttonShape,
        textStyle: buttonText,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: colorScheme.primary,
        side: BorderSide(color: colorScheme.outline, width: 1.5),
        shape: buttonShape,
        textStyle: buttonText,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      ),
    ),
  );
}

final ThemeData appThemeLight = _buildTheme(_colorSchemeLight, kBackgroundLight);
final ThemeData appThemeDark = _buildTheme(_colorSchemeDark, kBackgroundDark);
