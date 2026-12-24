import 'package:flutter/material.dart';

/// Colours of the table. All sizes in the app are in design units: see
/// ScaledCanvas, which fits the design to the screen.
abstract final class Felt {
  /// Main colour of assets/images/felt.jpg, shown until it is decoded.
  static const cloth = Color(0xFF024B00);

  /// Sheets and wells lying on the felt.
  static const panel = Color(0xFF062A0B);
  static const well = Color(0x73001503);
  static const line = Color(0x33E6DAC3);

  static const bone = Color(0xFFE6DAC3);
  static const boneMuted = Color(0xFFB4C2AC);
  static const boneFaint = Color(0xFF8CA386);
  static const ink = Color(0xFF0B1F0D);

  static const card = Color(0xFFD9CEB8);
  static const cardRed = Color(0xFFB2301F);

  /// Laid over the cloth when time is running out. The pattern stays visible.
  static const warning = Color(0xC7821209);
  static const danger = Color(0xFFF08A73);

}

/// Bricolage Grotesque is a variable font: weight and width are set through
/// variations, because FontWeight alone does not reach all of its axes.
abstract final class FeltType {
  static const family = 'Bricolage';

  static List<FontVariation> _axes(double size, double weight, double width) => [
        FontVariation('opsz', size.clamp(12, 96).toDouble()),
        FontVariation('wdth', width),
        FontVariation('wght', weight),
      ];

  /// Condensed figures and titles, legible from across the room. Figures are
  /// tabular, so a running clock does not jitter.
  static TextStyle display(double size, {Color color = Felt.bone, double weight = 680, double width = 75}) =>
      TextStyle(
        fontFamily: family,
        fontSize: size,
        height: 1.05,
        color: color,
        fontWeight: FontWeight.w700,
        fontVariations: _axes(size, weight, width),
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  static TextStyle text(double size, {Color color = Felt.bone, double weight = 520}) =>
      TextStyle(
        fontFamily: family,
        fontSize: size,
        height: 1.25,
        color: color,
        fontWeight: weight >= 600 ? FontWeight.w600 : FontWeight.w500,
        fontVariations: _axes(size, weight, 92),
      );
}

/// Theme of settings and dialogs, which follow the Dark Mode setting. The
/// table itself always looks the same.
ThemeData _feltThemeData(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final surface = dark ? const Color(0xFF062A0B) : const Color(0xFFCFC6B3);
  final raised = dark ? const Color(0xFF0C3A13) : const Color(0xFFDDD5C4);
  final onSurface = dark ? Felt.bone : Felt.ink;
  final muted = dark ? Felt.boneMuted : const Color(0xFF45543F);
  final primary = dark ? Felt.bone : const Color(0xFF0B4A12);
  final onPrimary = dark ? Felt.ink : const Color(0xFFEDE5D4);

  final scheme = ColorScheme.fromSeed(
    seedColor: Felt.cloth,
    brightness: brightness,
  ).copyWith(
    primary: primary,
    onPrimary: onPrimary,
    surface: surface,
    onSurface: onSurface,
    onSurfaceVariant: muted,
    surfaceContainer: raised,
    surfaceContainerHigh: raised,
    surfaceContainerHighest: dark ? const Color(0xFF1A4F20) : const Color(0xFFBDB39E),
    outline: muted,
    error: dark ? Felt.danger : Felt.cardRed,
  );

  TextStyle t(double size, [double weight = 520]) =>
      FeltType.text(size, color: onSurface, weight: weight);

  final buttonShape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(40));
  const buttonSize = Size(140, 72);
  const buttonPadding = EdgeInsets.symmetric(horizontal: 36);

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: surface,
    fontFamily: FeltType.family,
    textTheme: TextTheme(
      titleLarge: t(34, 680),
      titleMedium: t(26, 600),
      bodyLarge: t(26),
      bodyMedium: t(24),
      bodySmall: t(20),
      labelLarge: t(26, 650),
    ),
    iconTheme: IconThemeData(size: 34, color: onSurface),
    dialogTheme: DialogThemeData(
      backgroundColor: raised,
      titleTextStyle: FeltType.display(44, color: onSurface),
      contentTextStyle: FeltType.text(26, color: muted),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(36)),
      insetPadding: const EdgeInsets.all(48),
      actionsPadding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      constraints: const BoxConstraints(minWidth: 480, maxWidth: 640),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: primary,
        foregroundColor: onPrimary,
        textStyle: FeltType.text(26, weight: 680),
        minimumSize: buttonSize,
        padding: buttonPadding,
        shape: buttonShape,
        iconSize: 36,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: onSurface,
        textStyle: FeltType.text(26, weight: 600),
        minimumSize: buttonSize,
        padding: buttonPadding,
        shape: buttonShape,
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      width: 560,
      backgroundColor: Felt.bone,
      contentTextStyle: FeltType.text(26, color: Felt.ink, weight: 600),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    tooltipTheme: TooltipThemeData(
      textStyle: FeltType.text(20, color: Felt.ink),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      decoration: BoxDecoration(
        color: Felt.bone,
        borderRadius: BorderRadius.circular(12),
      ),
    ),
  );
}

/// Also used, whatever the setting, for sheets and fields lying on the table.
final ThemeData tableTheme = _feltThemeData(Brightness.dark);

final ThemeData lightTheme = _feltThemeData(Brightness.light);
