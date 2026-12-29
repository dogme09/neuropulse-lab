import 'package:material_ui/material_ui.dart';

/// 3 Clinical Visual Themes from Design Competition Winner #10
/// ("Adaptive Cortex Studio"): Deep ICU Dark, Daylight Clinic, Night-Watch Amber.
enum NeuroThemeMode {
  icuDark('icu_dark'),
  daylightClinic('daylight_clinic'),
  nightWatchAmber('night_watch_amber');

  final String storageKey;
  const NeuroThemeMode(this.storageKey);

  static NeuroThemeMode fromKey(String? key) {
    for (final m in values) {
      if (m.storageKey == key) return m;
    }
    return NeuroThemeMode.icuDark;
  }
}

/// Core Deep ICU Dark palette constants upgraded to WCAG AA+ contrast ratios
/// (≥4.5:1 body/muted text, ≥7:1 clinical waveform & numerical telemetry).
class AppColors {
  static const Color bg = Color(0xFF080E18);
  static const Color surface = Color(0xFF101A2B);
  static const Color surfaceElevated = Color(0xFF18263D);
  static const Color border = Color(0xFF263B59);

  static const Color teal = Color(0xFF00DEC0);
  static const Color phosphorGreen = Color(0xFF2EE59D);
  static const Color cyan = Color(0xFF38BDF8);
  static const Color amber = Color(0xFFF59E0B);
  static const Color coral = Color(0xFFFF5E73);
  static const Color gold = Color(0xFFFACC15);

  static const Color textPrimary = Color(0xFFF1F5F9);
  static const Color textSecondary = Color(0xFFA3B4C8);
  static const Color textMuted = Color(0xFF8A9BB0); // Upgraded from #64748B for WCAG AA+
}

/// Adaptive ThemeExtension powering all 3 Adaptive Cortex Studio palettes
/// (Deep ICU Dark | Daylight Clinic | Night-Watch Amber).
class NeuroPalette extends ThemeExtension<NeuroPalette> {
  final NeuroThemeMode mode;
  final Color bg;
  final Color surface;
  final Color elevated;
  final Color border;
  final Color primary;
  final Color onPrimary;
  final Color accent;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color alert;
  final Color specularRim;
  final Color traceColor;
  final bool isLight;

  const NeuroPalette({
    required this.mode,
    required this.bg,
    required this.surface,
    required this.elevated,
    required this.border,
    required this.primary,
    required this.onPrimary,
    required this.accent,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.alert,
    required this.specularRim,
    required this.traceColor,
    required this.isLight,
  });

  static const NeuroPalette icuDark = NeuroPalette(
    mode: NeuroThemeMode.icuDark,
    bg: Color(0xFF080E18),
    surface: Color(0xFF101A2B),
    elevated: Color(0xFF18263D),
    border: Color(0xFF263B59),
    primary: Color(0xFF00DEC0),
    onPrimary: Color(0xFF041418),
    accent: Color(0xFF38BDF8),
    textPrimary: Color(0xFFF1F5F9),
    textSecondary: Color(0xFFA3B4C8),
    textMuted: Color(0xFF8A9BB0),
    alert: Color(0xFFFF5E73),
    specularRim: Color(0x1EFFFFFF),
    traceColor: Color(0xFF00DEC0),
    isLight: false,
  );

  static const NeuroPalette daylightClinic = NeuroPalette(
    mode: NeuroThemeMode.daylightClinic,
    bg: Color(0xFFF4F7FA),
    surface: Color(0xFFFFFFFF),
    elevated: Color(0xFFEBF1F6),
    border: Color(0xFFCBD6E2),
    primary: Color(0xFF007A6E),
    onPrimary: Color(0xFFFFFFFF),
    accent: Color(0xFF026AA2),
    textPrimary: Color(0xFF0F172A),
    textSecondary: Color(0xFF475569),
    textMuted: Color(0xFF5B6B7F),
    alert: Color(0xFFC81E3A),
    specularRim: Color(0x140F172A),
    traceColor: Color(0xFF007A6E),
    isLight: true,
  );

  static const NeuroPalette nightWatchAmber = NeuroPalette(
    mode: NeuroThemeMode.nightWatchAmber,
    bg: Color(0xFF0E0A07),
    surface: Color(0xFF19120D),
    elevated: Color(0xFF261B13),
    border: Color(0xFF3F2D1F),
    primary: Color(0xFFF59E0B),
    onPrimary: Color(0xFF160E05),
    accent: Color(0xFFFB923C),
    textPrimary: Color(0xFFFDF3E7),
    textSecondary: Color(0xFFC4A88B),
    textMuted: Color(0xFFA38A70),
    alert: Color(0xFFEF4444),
    specularRim: Color(0x22F59E0B),
    traceColor: Color(0xFFF59E0B),
    isLight: false,
  );

  static NeuroPalette forMode(NeuroThemeMode mode) {
    switch (mode) {
      case NeuroThemeMode.icuDark:
        return icuDark;
      case NeuroThemeMode.daylightClinic:
        return daylightClinic;
      case NeuroThemeMode.nightWatchAmber:
        return nightWatchAmber;
    }
  }

  static NeuroPalette of(BuildContext context) {
    return Theme.of(context).extension<NeuroPalette>() ?? icuDark;
  }

  @override
  NeuroPalette copyWith({
    NeuroThemeMode? mode,
    Color? bg,
    Color? surface,
    Color? elevated,
    Color? border,
    Color? primary,
    Color? onPrimary,
    Color? accent,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? alert,
    Color? specularRim,
    Color? traceColor,
    bool? isLight,
  }) {
    return NeuroPalette(
      mode: mode ?? this.mode,
      bg: bg ?? this.bg,
      surface: surface ?? this.surface,
      elevated: elevated ?? this.elevated,
      border: border ?? this.border,
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      accent: accent ?? this.accent,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      alert: alert ?? this.alert,
      specularRim: specularRim ?? this.specularRim,
      traceColor: traceColor ?? this.traceColor,
      isLight: isLight ?? this.isLight,
    );
  }

  @override
  NeuroPalette lerp(ThemeExtension<NeuroPalette>? other, double t) {
    if (other is! NeuroPalette) return this;
    return NeuroPalette(
      mode: t < 0.5 ? mode : other.mode,
      bg: Color.lerp(bg, other.bg, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      elevated: Color.lerp(elevated, other.elevated, t)!,
      border: Color.lerp(border, other.border, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      alert: Color.lerp(alert, other.alert, t)!,
      specularRim: Color.lerp(specularRim, other.specularRim, t)!,
      traceColor: Color.lerp(traceColor, other.traceColor, t)!,
      isLight: t < 0.5 ? isLight : other.isLight,
    );
  }
}

class AppTheme {
  static ThemeData buildDarkTheme() => buildTheme(NeuroThemeMode.icuDark);

  static ThemeData buildTheme(NeuroThemeMode mode) {
    final p = NeuroPalette.forMode(mode);
    final base = p.isLight
        ? ThemeData.light(useMaterial3: true)
        : ThemeData.dark(useMaterial3: true);

    final colorScheme = p.isLight
        ? ColorScheme.light(
            primary: p.primary,
            secondary: p.accent,
            surface: p.surface,
            error: p.alert,
            onPrimary: p.onPrimary,
            onSecondary: Colors.white,
            onSurface: p.textPrimary,
          )
        : ColorScheme.dark(
            primary: p.primary,
            secondary: p.accent,
            surface: p.surface,
            error: p.alert,
            onPrimary: p.onPrimary,
            onSecondary: p.onPrimary,
            onSurface: p.textPrimary,
          );

    return base.copyWith(
      scaffoldBackgroundColor: p.bg,
      colorScheme: colorScheme,
      extensions: [p],
      appBarTheme: AppBarTheme(
        backgroundColor: p.bg,
        foregroundColor: p.textPrimary,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: p.textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.1,
        ),
      ),
      cardTheme: CardThemeData(
        color: p.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: p.border, width: 1),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: p.primary,
          foregroundColor: p.onPrimary,
          elevation: 0,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 14.5,
            letterSpacing: 0.2,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.textPrimary,
          side: BorderSide(color: p.border, width: 1.2),
          minimumSize: const Size(48, 46),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 13.5,
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: p.surface,
        indicatorColor: p.primary.withValues(alpha: p.isLight ? 0.14 : 0.18),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            color: selected ? p.primary : p.textSecondary,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? p.primary : p.textSecondary,
            size: 23,
          );
        }),
      ),
      dividerColor: p.border,
    );
  }
}
