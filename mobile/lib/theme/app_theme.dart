import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  static const teal = Color(0xFF0D7377);
  static const tealDeep = Color(0xFF095456);
  static const mint = Color(0xFF14919B);
  static const sand = Color(0xFFF7F4EF);
  static const ink = Color(0xFF1A2B2C);
  static const muted = Color(0xFF5C6B73);
  static const amber = Color(0xFFE2A93B);
  static const coral = Color(0xFFE07A5F);
  static const white = Color(0xFFFFFFFF);
  static const card = Color(0xFFFFFFFF);
  static const line = Color(0xFFE3E8EA);
  static const danger = Color(0xFFB42318);
}

class AppSpace {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 16.0;
  static const lg = 24.0;
  static const xl = 32.0;
  static const xxl = 48.0;
}

class AppMotion {
  static const tap = Duration(milliseconds: 150);
  static const std = Duration(milliseconds: 200);
  static const enter = Duration(milliseconds: 240);
}

class AppRadii {
  static const sm = 10.0;
  static const md = 14.0;
  static const lg = 18.0;
}

extension AppThemeContext on BuildContext {
  Color get mutedColor {
    final scheme = Theme.of(this).colorScheme;
    return scheme.onSurfaceVariant;
  }
}

class AppTheme {
  static const Size tapTarget = Size(48, 48);

  static ButtonStyle _fill({required Color background, required Color foreground}) {
    return ElevatedButton.styleFrom(
      backgroundColor: background,
      foregroundColor: foreground,
      disabledBackgroundColor: background.withValues(alpha: 0.4),
      disabledForegroundColor: foreground.withValues(alpha: 0.8),
      elevation: 0,
      minimumSize: tapTarget,
      tapTargetSize: MaterialTapTargetSize.padded,
      animationDuration: AppMotion.tap,
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.md)),
      textStyle: GoogleFonts.manrope(fontWeight: FontWeight.w700, fontSize: 15, height: 1.5),
    );
  }

  static ButtonStyle _outline({required Color foreground, required Color border}) {
    return OutlinedButton.styleFrom(
      foregroundColor: foreground,
      minimumSize: tapTarget,
      tapTargetSize: MaterialTapTargetSize.padded,
      side: BorderSide(color: border, width: 1.4),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.md)),
      textStyle: GoogleFonts.manrope(fontWeight: FontWeight.w700, fontSize: 15, height: 1.5),
    );
  }

  static TextButtonThemeData _textButtons(Color foreground) {
    return TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: foreground,
        minimumSize: tapTarget,
        tapTargetSize: MaterialTapTargetSize.padded,
        textStyle: GoogleFonts.manrope(fontWeight: FontWeight.w700, fontSize: 14, height: 1.4),
      ),
    );
  }

  static ThemeData light() {
    const outline = AppColors.line;
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      scaffoldBackgroundColor: AppColors.sand,
      dividerColor: outline,
      colorScheme: const ColorScheme.light(
        primary: AppColors.teal,
        onPrimary: Colors.white,
        secondary: AppColors.amber,
        onSecondary: AppColors.ink,
        surface: AppColors.white,
        onSurface: AppColors.ink,
        onSurfaceVariant: AppColors.muted,
        outline: outline,
        error: AppColors.danger,
        onError: Colors.white,
      ),
    );

    return _finish(
      base,
      ink: AppColors.ink,
      muted: AppColors.muted,
      nav: AppColors.white,
      indicator: AppColors.teal.withValues(alpha: 0.12),
      selectedLabel: AppColors.tealDeep,
      fill: AppColors.teal,
      outlineFg: AppColors.tealDeep,
      outlineBd: AppColors.teal,
      fieldFill: Colors.white,
      fieldLine: outline,
      focus: AppColors.teal,
      chipFill: AppColors.teal.withValues(alpha: 0.08),
      chipLabel: AppColors.tealDeep,
    );
  }

  static ThemeData dark() {
    const night = Color(0xFF101718);
    const card = Color(0xFF1B2628);
    const ink = Color(0xFFF3F6F6);
    const muted = Color(0xFFB7C3C6);
    const line = Color(0xFF2C3A3C);
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      scaffoldBackgroundColor: night,
      dividerColor: line,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.mint,
        onPrimary: Colors.white,
        secondary: AppColors.amber,
        onSecondary: night,
        surface: card,
        onSurface: ink,
        onSurfaceVariant: muted,
        outline: line,
        error: Color(0xFFFFB4A8),
        onError: Color(0xFF3B0906),
      ),
    );

    return _finish(
      base,
      ink: ink,
      muted: muted,
      nav: card,
      indicator: AppColors.teal.withValues(alpha: 0.28),
      selectedLabel: const Color(0xFF8ED4D8),
      fill: AppColors.teal,
      outlineFg: const Color(0xFF8ED4D8),
      outlineBd: AppColors.mint,
      fieldFill: card,
      fieldLine: line,
      focus: AppColors.mint,
      chipFill: AppColors.teal.withValues(alpha: 0.22),
      chipLabel: const Color(0xFFD7F3F4),
    );
  }

  static ThemeData _finish(
    ThemeData base, {
    required Color ink,
    required Color muted,
    required Color nav,
    required Color indicator,
    required Color selectedLabel,
    required Color fill,
    required Color outlineFg,
    required Color outlineBd,
    required Color fieldFill,
    required Color fieldLine,
    required Color focus,
    required Color chipFill,
    required Color chipLabel,
  }) {
    final radius = BorderRadius.circular(AppRadii.md);
    return base.copyWith(
      textTheme: GoogleFonts.manropeTextTheme(base.textTheme).apply(
        bodyColor: ink,
        displayColor: ink,
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: FadeUpwardsPageTransitionsBuilder(),
        },
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        foregroundColor: ink,
        titleTextStyle: GoogleFonts.sora(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: ink,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: nav,
        height: 72,
        elevation: 0,
        indicatorColor: indicator,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(size: 24, color: selected ? selectedLabel : muted);
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return GoogleFonts.manrope(
            fontSize: 12,
            height: 1.3,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
            color: selected ? selectedLabel : muted,
          );
        }),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(style: _fill(background: fill, foreground: Colors.white)),
      outlinedButtonTheme: OutlinedButtonThemeData(style: _outline(foreground: outlineFg, border: outlineBd)),
      textButtonTheme: _textButtons(outlineFg),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: tapTarget,
          tapTargetSize: MaterialTapTargetSize.padded,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.sm)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: fieldFill,
        floatingLabelBehavior: FloatingLabelBehavior.auto,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        hintStyle: GoogleFonts.manrope(color: muted, fontSize: 15, height: 1.4),
        labelStyle: GoogleFonts.manrope(color: muted, fontWeight: FontWeight.w600),
        errorStyle: GoogleFonts.manrope(color: base.colorScheme.error, fontWeight: FontWeight.w600, height: 1.3),
        border: OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: fieldLine)),
        enabledBorder: OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: fieldLine)),
        focusedBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: focus, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: base.colorScheme.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: base.colorScheme.error, width: 1.6),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: chipFill,
        selectedColor: fill.withValues(alpha: 0.18),
        labelStyle: GoogleFonts.manrope(color: chipLabel, fontWeight: FontWeight.w600),
        side: BorderSide.none,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.sm)),
      ),
    );
  }
}
