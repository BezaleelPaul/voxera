import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// VOXERA Aurora Design Language
///
/// A reimagining of the product surface: deep monsoon-night glass, iridescent
/// saffron-to-aqua gradients, and oversized editorial type. The visual language
/// is intentionally quiet when idle and alive when the user speaks.
class VColors {
  VColors._();

  static const Color void_ = Color(0xFF05060C);
  static const Color deep = Color(0xFF0A0C16);
  static const Color panel = Color(0xFF111424);
  static const Color panelRaised = Color(0xFF171B30);
  static const Color hairline = Color(0x22FFFFFF);

  static const Color iris = Color(0xFF7C5CFF);
  static const Color cobalt = Color(0xFF4F8CFF);
  static const Color aqua = Color(0xFF2EE6C5);
  static const Color saffron = Color(0xFFFFB259);
  static const Color rose = Color(0xFFFF6B8B);

  static const Color text = Color(0xFFF4F3FF);
  static const Color textMuted = Color(0xFF9A9CB8);
  static const Color textFaint = Color(0xFF676A85);

  static const Color success = Color(0xFF35D49A);
  static const Color danger = Color(0xFFFF5C6E);
}

class VGradients {
  VGradients._();

  static const LinearGradient aurora = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      VColors.saffron,
      VColors.rose,
      VColors.iris,
      VColors.cobalt,
      VColors.aqua,
    ],
  );

  static const LinearGradient voice = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [VColors.iris, VColors.cobalt, VColors.aqua],
  );

  static const LinearGradient warm = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [VColors.saffron, VColors.rose],
  );

  static const LinearGradient cool = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [VColors.cobalt, VColors.aqua],
  );

  static LinearGradient glass({double top = 0.10, double bottom = 0.03}) {
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        Colors.white.withValues(alpha: top),
        Colors.white.withValues(alpha: bottom),
      ],
    );
  }
}

class VText {
  VText._();

  static String? get _family => GoogleFonts.plusJakartaSans().fontFamily;

  static TextStyle get display => TextStyle(
    fontFamily: _family,
    fontSize: 42,
    height: 1.05,
    fontWeight: FontWeight.w800,
    letterSpacing: -1.2,
    color: VColors.text,
  );

  static TextStyle get headline => TextStyle(
    fontFamily: _family,
    fontSize: 28,
    height: 1.12,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.6,
    color: VColors.text,
  );

  static TextStyle get title => TextStyle(
    fontFamily: _family,
    fontSize: 18,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.2,
    color: VColors.text,
  );

  static TextStyle get body => TextStyle(
    fontFamily: _family,
    fontSize: 14.5,
    height: 1.5,
    fontWeight: FontWeight.w500,
    color: VColors.text,
  );

  static TextStyle get caption => TextStyle(
    fontFamily: _family,
    fontSize: 12,
    height: 1.4,
    fontWeight: FontWeight.w500,
    color: VColors.textMuted,
  );

  static TextStyle get micro => TextStyle(
    fontFamily: _family,
    fontSize: 10.5,
    fontWeight: FontWeight.w800,
    letterSpacing: 1.4,
    color: VColors.textFaint,
  );
}

class VShadows {
  VShadows._();

  static List<BoxShadow> get panel => [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.45),
      blurRadius: 40,
      offset: const Offset(0, 24),
    ),
  ];

  static List<BoxShadow> glow(
    Color color, {
    double blur = 36,
    double alpha = 0.45,
  }) => [
    BoxShadow(
      color: color.withValues(alpha: alpha),
      blurRadius: blur,
      spreadRadius: 2,
    ),
  ];
}

class VoxeraDesign {
  VoxeraDesign._();

  /// Dark, immersive surface used by every screen in the new experience.
  static ThemeData get darkTheme {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: VColors.void_,
      fontFamily: GoogleFonts.plusJakartaSans().fontFamily,
    );

    return base.copyWith(
      textTheme: base.textTheme.apply(
        fontFamily: GoogleFonts.plusJakartaSans().fontFamily,
        bodyColor: VColors.text,
        displayColor: VColors.text,
      ),
      colorScheme: const ColorScheme.dark(
        primary: VColors.iris,
        onPrimary: Colors.white,
        secondary: VColors.aqua,
        onSecondary: VColors.void_,
        tertiary: VColors.saffron,
        surface: VColors.panel,
        onSurface: VColors.text,
        error: VColors.danger,
        onError: Colors.white,
      ),
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: VColors.text,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: VText.title,
      ),
      dividerTheme: const DividerThemeData(
        color: VColors.hairline,
        thickness: 1,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: VColors.panel,
        modalBarrierColor: Color(0xCC02030A),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: VColors.panelRaised,
        contentTextStyle: VText.body,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.04),
        hintStyle: VText.caption,
        labelStyle: VText.caption,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 18,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: VColors.hairline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: VColors.hairline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: VColors.aqua, width: 1.6),
        ),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: VColors.aqua,
        inactiveTrackColor: Colors.white.withValues(alpha: 0.12),
        thumbColor: VColors.text,
        overlayColor: VColors.aqua.withValues(alpha: 0.15),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? VColors.void_
              : VColors.textMuted,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? VColors.aqua
              : Colors.white.withValues(alpha: 0.12),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: Colors.white.withValues(alpha: 0.05),
        selectedColor: VColors.iris.withValues(alpha: 0.28),
        side: const BorderSide(color: VColors.hairline),
        labelStyle: VText.caption.copyWith(color: VColors.text),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      ),
    );
  }

  /// High-contrast variant respects the accessibility toggle without losing
  /// the new layout language.
  static ThemeData get highContrastTheme {
    final base = darkTheme;
    return base.copyWith(
      scaffoldBackgroundColor: Colors.black,
      colorScheme: const ColorScheme.dark(
        primary: Color(0xFFFFEA00),
        onPrimary: Colors.black,
        secondary: Color(0xFFFFEA00),
        onSecondary: Colors.black,
        surface: Colors.black,
        onSurface: Colors.white,
      ),
    );
  }

  static ThemeData theme({bool highContrast = false}) =>
      highContrast ? highContrastTheme : darkTheme;
}
