import 'package:flutter/material.dart';

/// Paleta "Vitrina": crema, tinta y terracota (claro) / carbón cálido (oscuro).
class Palette {
  final Color bg, surface, surfaceAlt, ink, muted, line;
  final bool isDark;

  const Palette._(this.bg, this.surface, this.surfaceAlt, this.ink, this.muted, this.line, this.isDark);

  static const light = Palette._(
    Color(0xFFF4EFE8), Color(0xFFFFFFFF), Color(0xFFEAE3D8),
    Color(0xFF17140F), Color(0xFF7A7268), Color(0xFFE3DBCF), false,
  );
  static const dark = Palette._(
    Color(0xFF0F0E0D), Color(0xFF1A1816), Color(0xFF26231F),
    Color(0xFFF4EFE8), Color(0xFFA39B90), Color(0xFF2E2A25), true,
  );

  static Palette of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;

  // Colores de marca (iguales en ambos modos)
  static const accent = Color(0xFFD9572B); // terracota
  static const forest = Color(0xFF1F3D34); // verde bosque
  static const gold = Color(0xFFE3B261);
  static const success = Color(0xFF2E8B57);
  static const warning = Color(0xFFE09A2D);
  static const danger = Color(0xFFD64545);
}

/// Títulos con serifa elegante.
TextStyle serif(double size, {FontWeight weight = FontWeight.w600, Color? color, double? height, double? spacing}) =>
    TextStyle(fontFamily: 'Fraunces', fontSize: size, fontWeight: weight, color: color, height: height, letterSpacing: spacing ?? -0.5);

class AppTheme {
  static ThemeData light() => _build(Palette.light, Brightness.light);
  static ThemeData dark() => _build(Palette.dark, Brightness.dark);

  static ThemeData _build(Palette p, Brightness b) {
    final scheme = ColorScheme.fromSeed(
      seedColor: Palette.accent,
      brightness: b,
      dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
    ).copyWith(
      primary: Palette.accent,
      onPrimary: Colors.white,
      surface: p.surface,
      onSurface: p.ink,
      onSurfaceVariant: p.muted,
      outlineVariant: p.line,
    );
    final base = ThemeData(brightness: b, useMaterial3: true, colorScheme: scheme, fontFamily: 'Manrope');
    final text = base.textTheme.apply(
      fontFamily: 'Manrope',
      bodyColor: p.ink,
      displayColor: p.ink,
    );

    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: c, width: w),
        );

    return base.copyWith(
      scaffoldBackgroundColor: p.bg,
      textTheme: text,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        foregroundColor: p.ink,
        centerTitle: true,
        titleTextStyle: serif(22, color: p.ink),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: p.surface,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.surface,
        hintStyle: TextStyle(color: p.muted),
        labelStyle: TextStyle(color: p.muted),
        prefixIconColor: p.muted,
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 17),
        border: border(p.line),
        enabledBorder: border(p.line),
        focusedBorder: border(Palette.accent, 1.6),
        errorBorder: border(Palette.danger),
        focusedErrorBorder: border(Palette.danger, 1.6),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: Palette.accent,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(58),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          textStyle: const TextStyle(fontFamily: 'Manrope', fontSize: 16, fontWeight: FontWeight.w800),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.ink,
          side: BorderSide(color: p.line, width: 1.4),
          minimumSize: const Size.fromHeight(58),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          textStyle: const TextStyle(fontFamily: 'Manrope', fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: p.surface,
        side: BorderSide(color: p.line),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        labelStyle: TextStyle(fontFamily: 'Manrope', fontWeight: FontWeight.w700, color: p.ink),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Colors.white : null),
        trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Palette.accent : null),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: p.isDark ? const Color(0xFFF4EFE8) : const Color(0xFF17140F),
        contentTextStyle: TextStyle(fontFamily: 'Manrope', 
          color: p.isDark ? const Color(0xFF17140F) : Colors.white,
          fontWeight: FontWeight.w600,
        ),
        actionTextColor: Palette.accent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(builders: {
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
      }),
    );
  }
}

/// Ícono, fondo suave y color fuerte de cada categoría.
class CategoryStyle {
  final IconData icon;
  final Color tintLight, tintDark, strong;
  const CategoryStyle(this.icon, this.tintLight, this.tintDark, this.strong);

  Color tint(BuildContext context) => Palette.of(context).isDark ? tintDark : tintLight;

  static const all = <String, CategoryStyle>{
    'Tecnología': CategoryStyle(Icons.devices_other_rounded, Color(0xFFDDE4EC), Color(0xFF1E2630), Color(0xFF3D5A80)),
    'Moda': CategoryStyle(Icons.checkroom_rounded, Color(0xFFF1DDD5), Color(0xFF2E2320), Color(0xFFD9572B)),
    'Hogar': CategoryStyle(Icons.weekend_rounded, Color(0xFFE9E1D3), Color(0xFF2A261F), Color(0xFFA47551)),
    'Belleza': CategoryStyle(Icons.spa_rounded, Color(0xFFEEDFE4), Color(0xFF2D2226), Color(0xFFC2577A)),
    'Deportes': CategoryStyle(Icons.sports_tennis_rounded, Color(0xFFDCE9DF), Color(0xFF1D2A22), Color(0xFF2E8B57)),
    'Alimentos': CategoryStyle(Icons.local_cafe_rounded, Color(0xFFF3E6CC), Color(0xFF2D271C), Color(0xFFE0A43A)),
  };

  static List<String> get names => all.keys.toList();
  static CategoryStyle of(String c) => all[c] ?? all['Hogar']!;
}

/// Formato de moneda en soles: S/ 1,234.50
String money(double v, {bool decimals = true}) {
  final parts = v.toStringAsFixed(decimals ? 2 : 0).split('.');
  final intPart = parts[0].replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
  return decimals ? 'S/ $intPart.${parts[1]}' : 'S/ $intPart';
}

/// Formato compacto: S/ 75.3 mil
String moneyShort(double v) {
  if (v >= 1000000) return 'S/ ${(v / 1000000).toStringAsFixed(1)} M';
  if (v >= 1000) return 'S/ ${(v / 1000).toStringAsFixed(1)} mil';
  return money(v);
}
