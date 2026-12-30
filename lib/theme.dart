import 'package:material_ui/material_ui.dart';

@immutable
class CalcColors extends ThemeExtension<CalcColors> {
  const CalcColors({
    required this.squareAccent,
    required this.cubeAccent,
    required this.exactColor,
    required this.imaginaryColor,
    required this.cardBorder,
    required this.mutedSurface,
    required this.keySurface,
    required this.keyActionSurface,
  });

  final Color squareAccent;
  final Color cubeAccent;
  final Color exactColor;
  final Color imaginaryColor;
  final Color cardBorder;
  final Color mutedSurface;
  final Color keySurface;
  final Color keyActionSurface;

  static const light = CalcColors(
    squareAccent: Color(0xFF0F766E),
    cubeAccent: Color(0xFFB45309),
    exactColor: Color(0xFF047857),
    imaginaryColor: Color(0xFFBE123C),
    cardBorder: Color(0xFFD9E2E1),
    mutedSurface: Color(0xFFEDF2F1),
    keySurface: Color(0xFFFFFFFF),
    keyActionSurface: Color(0xFFE6EFEE),
  );

  static const dark = CalcColors(
    squareAccent: Color(0xFF2DD4BF),
    cubeAccent: Color(0xFFFBBF24),
    exactColor: Color(0xFF34D399),
    imaginaryColor: Color(0xFFFB7185),
    cardBorder: Color(0xFF293535),
    mutedSurface: Color(0xFF1A2222),
    keySurface: Color(0xFF1B2424),
    keyActionSurface: Color(0xFF223030),
  );

  @override
  CalcColors copyWith({
    Color? squareAccent,
    Color? cubeAccent,
    Color? exactColor,
    Color? imaginaryColor,
    Color? cardBorder,
    Color? mutedSurface,
    Color? keySurface,
    Color? keyActionSurface,
  }) {
    return CalcColors(
      squareAccent: squareAccent ?? this.squareAccent,
      cubeAccent: cubeAccent ?? this.cubeAccent,
      exactColor: exactColor ?? this.exactColor,
      imaginaryColor: imaginaryColor ?? this.imaginaryColor,
      cardBorder: cardBorder ?? this.cardBorder,
      mutedSurface: mutedSurface ?? this.mutedSurface,
      keySurface: keySurface ?? this.keySurface,
      keyActionSurface: keyActionSurface ?? this.keyActionSurface,
    );
  }

  @override
  CalcColors lerp(covariant CalcColors? other, double t) {
    if (other == null) return this;
    return CalcColors(
      squareAccent: Color.lerp(squareAccent, other.squareAccent, t)!,
      cubeAccent: Color.lerp(cubeAccent, other.cubeAccent, t)!,
      exactColor: Color.lerp(exactColor, other.exactColor, t)!,
      imaginaryColor: Color.lerp(imaginaryColor, other.imaginaryColor, t)!,
      cardBorder: Color.lerp(cardBorder, other.cardBorder, t)!,
      mutedSurface: Color.lerp(mutedSurface, other.mutedSurface, t)!,
      keySurface: Color.lerp(keySurface, other.keySurface, t)!,
      keyActionSurface: Color.lerp(keyActionSurface, other.keyActionSurface, t)!,
    );
  }
}

class AppTheme {
  AppTheme._();

  static const _primaryLight = Color(0xFF0F766E);
  static const _primaryDark = Color(0xFF2DD4BF);

  static ThemeData light() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: _primaryLight,
      brightness: Brightness.light,
      primary: _primaryLight,
      onPrimary: Colors.white,
      secondary: const Color(0xFFB45309),
      surface: const Color(0xFFF5F8F7),
      onSurface: const Color(0xFF102020),
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: const Color(0xFFF5F8F7),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFFD9E2E1)),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFFF5F8F7),
        foregroundColor: Color(0xFF102020),
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        indicatorColor: const Color(0xFFCCEBE8),
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected
                ? const Color(0xFF0F766E)
                : const Color(0xFF526666),
          );
        }),
      ),
      extensions: const [CalcColors.light],
    );
  }

  static ThemeData dark() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: _primaryDark,
      brightness: Brightness.dark,
      primary: _primaryDark,
      onPrimary: const Color(0xFF042F2E),
      secondary: const Color(0xFFFBBF24),
      surface: const Color(0xFF0E1414),
      onSurface: const Color(0xFFE7F0EF),
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: const Color(0xFF0E1414),
      cardTheme: CardThemeData(
        color: const Color(0xFF161E1E),
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFF293535)),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF0E1414),
        foregroundColor: Color(0xFFE7F0EF),
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: const Color(0xFF141B1B),
        indicatorColor: const Color(0xFF134E4A),
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected
                ? const Color(0xFF2DD4BF)
                : const Color(0xFF91A6A5),
          );
        }),
      ),
      extensions: const [CalcColors.dark],
    );
  }
}

extension CalcColorsContext on BuildContext {
  CalcColors get calcColors => Theme.of(this).extension<CalcColors>()!;
}
