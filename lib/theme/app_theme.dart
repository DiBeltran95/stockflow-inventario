import 'package:flutter/material.dart';

/// Paleta y estilos de la fachada "StockFlow Inventario".
/// Estética oscura/futurista con acentos neón y superficies tipo vidrio.
class AppColors {
  static const Color bg = Color(0xFF070B16);
  static const Color bgAlt = Color(0xFF0C1324);
  static const Color surface = Color(0xFF111A2E);
  static const Color surfaceHi = Color(0xFF17233D);
  static const Color border = Color(0xFF223156);

  static const Color cyan = Color(0xFF22D3EE);
  static const Color blue = Color(0xFF3B82F6);
  static const Color purple = Color(0xFFA855F7);
  static const Color green = Color(0xFF34D399);
  static const Color amber = Color(0xFFFBBF24);
  static const Color red = Color(0xFFF87171);

  static const Color text = Color(0xFFE6EAF2);
  static const Color textMuted = Color(0xFF8A93A6);
  static const Color textFaint = Color(0xFF5A647A);

  static const LinearGradient neonGradient = LinearGradient(
    colors: [cyan, purple],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient bgGradient = LinearGradient(
    colors: [bg, bgAlt],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
}

class AppTheme {
  static ThemeData get dark {
    final base = ThemeData.dark(useMaterial3: true);
    final textTheme = base.textTheme.apply(
      bodyColor: AppColors.text,
      displayColor: AppColors.text,
    );

    return base.copyWith(
      scaffoldBackgroundColor: AppColors.bg,
      colorScheme: const ColorScheme.dark(
        surface: AppColors.surface,
        primary: AppColors.cyan,
        secondary: AppColors.purple,
        error: AppColors.red,
        onPrimary: AppColors.bg,
        onSurface: AppColors.text,
      ),
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: const TextStyle(
          color: AppColors.text,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
        ),
        iconTheme: const IconThemeData(color: AppColors.text),
      ),
      dividerColor: AppColors.border,
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.bgAlt,
        hintStyle: const TextStyle(color: AppColors.textFaint),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.cyan, width: 1.6),
        ),
      ),
    );
  }

  /// Estilo de títulos "tech" (fuente del sistema, con tracking amplio).
  static TextStyle display({
    double size = 20,
    FontWeight weight = FontWeight.w700,
    Color color = AppColors.text,
    double spacing = 1.0,
  }) {
    return TextStyle(
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: spacing,
    );
  }

  /// Estilo monoespaciado para cifras (fuentes mono del sistema).
  static const List<String> _monoFallback = [
    'Menlo',
    'SF Mono',
    'Consolas',
    'Roboto Mono',
    'monospace',
  ];

  static TextStyle mono({
    double size = 16,
    FontWeight weight = FontWeight.w600,
    Color color = AppColors.text,
  }) {
    return TextStyle(
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: 0.2,
      fontFamilyFallback: _monoFallback,
    );
  }
}
