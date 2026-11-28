import 'package:flutter/material.dart';

/// Theme-variant colour set, carried as a [ThemeExtension] so a light/dark
/// switch re-resolves (and can animate) every surface at once.
///
/// Values mirror the previous Avalonia `Palette.axaml`. The single restrained
/// indigo accent (#5E6AD2 family) is used everywhere; the indigo→violet
/// gradient is reserved for the primary action and the logo mark.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.brightness,
    required this.bg0,
    required this.bg1,
    required this.bg2,
    required this.inputBg,
    required this.surfaceHover,
    required this.surfacePressed,
    required this.hairline,
    required this.hairlineStrong,
    required this.scrim,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.accent,
    required this.accentHover,
    required this.accentPressed,
    required this.accentSubtle,
    required this.accentSelection,
    required this.accentDisabled,
    required this.onAccent,
    required this.onAccentMuted,
    required this.focusRing,
    required this.cardBorder,
    required this.cardBorderHover,
    required this.success,
    required this.successBg,
    required this.warning,
    required this.warningBg,
    required this.danger,
    required this.dangerHover,
    required this.dangerPressed,
    required this.dangerDisabled,
    required this.dangerBg,
    required this.appBgStops,
    required this.sidebarBgStops,
    required this.cardBgStops,
    required this.cardHoverBgStops,
    required this.accentGradientStops,
    required this.accentGradientHoverStops,
    required this.heroBgStops,
    required this.heroStops,
    required this.cardShadow,
    required this.liftShadow,
    required this.accentGlow,
  });

  final Brightness brightness;

  // Surfaces
  final Color bg0;
  final Color bg1;
  final Color bg2;
  final Color inputBg;
  final Color surfaceHover;
  final Color surfacePressed;
  final Color hairline;
  final Color hairlineStrong;
  final Color scrim;

  // Text
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;

  // Accent
  final Color accent;
  final Color accentHover;
  final Color accentPressed;
  final Color accentSubtle;
  final Color accentSelection;
  final Color accentDisabled;
  final Color onAccent;
  final Color onAccentMuted;
  final Color focusRing;

  // Cards
  final Color cardBorder;
  final Color cardBorderHover;

  // Semantic
  final Color success;
  final Color successBg;
  final Color warning;
  final Color warningBg;
  final Color danger;
  final Color dangerHover;
  final Color dangerPressed;
  final Color dangerDisabled;
  final Color dangerBg;

  // Gradient stop colours
  final List<Color> appBgStops;
  final List<Color> sidebarBgStops;
  final List<Color> cardBgStops;
  final List<Color> cardHoverBgStops;
  final List<Color> accentGradientStops;
  final List<Color> accentGradientHoverStops;
  final List<Color> heroBgStops;

  /// Hero gradient offsets — the mid stop differs between variants.
  final List<double> heroStops;

  // Elevation
  final List<BoxShadow> cardShadow;
  final List<BoxShadow> liftShadow;
  final List<BoxShadow> accentGlow;

  bool get isDark => brightness == Brightness.dark;

  LinearGradient get appGradient => LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: appBgStops,
      );

  LinearGradient get sidebarGradient => LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: sidebarBgStops,
      );

  LinearGradient get cardGradient => LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: cardBgStops,
      );

  LinearGradient get cardHoverGradient => LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: cardHoverBgStops,
      );

  LinearGradient get accentGradient => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: accentGradientStops,
      );

  LinearGradient get accentGradientHover => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: accentGradientHoverStops,
      );

  LinearGradient get heroGradient => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: heroBgStops,
        stops: heroStops,
      );

  static const dark = AppPalette(
    brightness: Brightness.dark,
    bg0: Color(0xFF141415),
    bg1: Color(0xFF1B1B1D),
    bg2: Color(0xFF232326),
    inputBg: Color(0xFF111113),
    surfaceHover: Color(0xFF28282C),
    surfacePressed: Color(0xFF303036),
    hairline: Color(0xFF2A2A2E),
    hairlineStrong: Color(0xFF3A3A40),
    scrim: Color(0x99000000),
    textPrimary: Color(0xFFECECED),
    textSecondary: Color(0xFFA0A0A8),
    textMuted: Color(0xFF707078),
    accent: Color(0xFF2872D4),
    accentHover: Color(0xFF3682E3),
    accentPressed: Color(0xFF1E5EB5),
    accentSubtle: Color(0x242872D4),
    accentSelection: Color(0x332872D4),
    accentDisabled: Color(0x662872D4),
    onAccent: Color(0xFFFFFFFF),
    onAccentMuted: Color(0xB3FFFFFF),
    focusRing: Color(0xFF62A0EA),
    cardBorder: Color(0xFF2C2C30),
    cardBorderHover: Color(0xFF404046),
    success: Color(0xFF3BB273),
    successBg: Color(0x243BB273),
    warning: Color(0xFFE5A024),
    warningBg: Color(0x24E5A024),
    danger: Color(0xFFE0484D),
    dangerHover: Color(0xFFEA5B60),
    dangerPressed: Color(0xFFC8373C),
    dangerDisabled: Color(0x66E0484D),
    dangerBg: Color(0x24E0484D),
    appBgStops: [Color(0xFF141415), Color(0xFF141415)],
    sidebarBgStops: [Color(0xFF18181A), Color(0xFF18181A)],
    cardBgStops: [Color(0xFF1C1C1E), Color(0xFF1C1C1E)],
    cardHoverBgStops: [Color(0xFF222225), Color(0xFF222225)],
    accentGradientStops: [Color(0xFF2872D4), Color(0xFF2872D4)],
    accentGradientHoverStops: [Color(0xFF3682E3), Color(0xFF3682E3)],
    heroBgStops: [Color(0xFF1C1C1E), Color(0xFF1C1C1E), Color(0xFF1C1C1E)],
    heroStops: [0.0, 0.5, 1.0],
    cardShadow: [
      BoxShadow(color: Color(0x26000000), blurRadius: 4, offset: Offset(0, 1)),
    ],
    liftShadow: [
      BoxShadow(color: Color(0x33000000), blurRadius: 6, offset: Offset(0, 2)),
    ],
    accentGlow: [],
  );

  /// Light variant. Crisp paper-neutral surfaces paired with flat borders.
  static const light = AppPalette(
    brightness: Brightness.light,
    bg0: Color(0xFFF3F3F1),
    bg1: Color(0xFFFFFFFF),
    bg2: Color(0xFFEBEBE8),
    inputBg: Color(0xFFFFFFFF),
    surfaceHover: Color(0xFFE6E6E2),
    surfacePressed: Color(0xFFDDDDD8),
    hairline: Color(0xFFDFDFDB),
    hairlineStrong: Color(0xFFC8C8C3),
    scrim: Color(0x59000000),
    textPrimary: Color(0xFF18181A),
    textSecondary: Color(0xFF5A5A60),
    textMuted: Color(0xFF86868D),
    accent: Color(0xFF1B64C4),
    accentHover: Color(0xFF1654A8),
    accentPressed: Color(0xFF11448A),
    accentSubtle: Color(0x181B64C4),
    accentSelection: Color(0x281B64C4),
    accentDisabled: Color(0x661B64C4),
    onAccent: Color(0xFFFFFFFF),
    onAccentMuted: Color(0xB3FFFFFF),
    focusRing: Color(0xFF1B64C4),
    cardBorder: Color(0xFFDFDFDB),
    cardBorderHover: Color(0xFFC2C2BC),
    success: Color(0xFF18794E),
    successBg: Color(0x1A18794E),
    warning: Color(0xFF9E6C00),
    warningBg: Color(0x1A9E6C00),
    danger: Color(0xFFCE2C31),
    dangerHover: Color(0xFFB7282D),
    dangerPressed: Color(0xFFA02226),
    dangerDisabled: Color(0x66CE2C31),
    dangerBg: Color(0x14CE2C31),
    appBgStops: [Color(0xFFF3F3F1), Color(0xFFF3F3F1)],
    sidebarBgStops: [Color(0xFFECECE9), Color(0xFFECECE9)],
    cardBgStops: [Color(0xFFFFFFFF), Color(0xFFFFFFFF)],
    cardHoverBgStops: [Color(0xFFFAF9F7), Color(0xFFFAF9F7)],
    accentGradientStops: [Color(0xFF1B64C4), Color(0xFF1B64C4)],
    accentGradientHoverStops: [Color(0xFF1654A8), Color(0xFF1654A8)],
    heroBgStops: [Color(0xFFFFFFFF), Color(0xFFFFFFFF), Color(0xFFFFFFFF)],
    heroStops: [0.0, 0.5, 1.0],
    cardShadow: [
      BoxShadow(color: Color(0x0D000000), blurRadius: 3, offset: Offset(0, 1)),
    ],
    liftShadow: [
      BoxShadow(color: Color(0x14000000), blurRadius: 5, offset: Offset(0, 2)),
    ],
    accentGlow: [],
  );

  @override
  AppPalette copyWith({Brightness? brightness}) =>
      brightness == null || brightness == this.brightness
          ? this
          : (brightness == Brightness.dark ? dark : light);

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    List<Color> cs(List<Color> a, List<Color> b) => [
          for (var i = 0; i < a.length; i++) c(a[i], b[i]),
        ];
    List<double> ds(List<double> a, List<double> b) => [
          for (var i = 0; i < a.length; i++) a[i] + (b[i] - a[i]) * t,
        ];
    List<BoxShadow> ss(List<BoxShadow> a, List<BoxShadow> b) =>
        BoxShadow.lerpList(a, b, t) ?? b;

    return AppPalette(
      brightness: t < 0.5 ? brightness : other.brightness,
      bg0: c(bg0, other.bg0),
      bg1: c(bg1, other.bg1),
      bg2: c(bg2, other.bg2),
      inputBg: c(inputBg, other.inputBg),
      surfaceHover: c(surfaceHover, other.surfaceHover),
      surfacePressed: c(surfacePressed, other.surfacePressed),
      hairline: c(hairline, other.hairline),
      hairlineStrong: c(hairlineStrong, other.hairlineStrong),
      scrim: c(scrim, other.scrim),
      textPrimary: c(textPrimary, other.textPrimary),
      textSecondary: c(textSecondary, other.textSecondary),
      textMuted: c(textMuted, other.textMuted),
      accent: c(accent, other.accent),
      accentHover: c(accentHover, other.accentHover),
      accentPressed: c(accentPressed, other.accentPressed),
      accentSubtle: c(accentSubtle, other.accentSubtle),
      accentSelection: c(accentSelection, other.accentSelection),
      accentDisabled: c(accentDisabled, other.accentDisabled),
      onAccent: c(onAccent, other.onAccent),
      onAccentMuted: c(onAccentMuted, other.onAccentMuted),
      focusRing: c(focusRing, other.focusRing),
      cardBorder: c(cardBorder, other.cardBorder),
      cardBorderHover: c(cardBorderHover, other.cardBorderHover),
      success: c(success, other.success),
      successBg: c(successBg, other.successBg),
      warning: c(warning, other.warning),
      warningBg: c(warningBg, other.warningBg),
      danger: c(danger, other.danger),
      dangerHover: c(dangerHover, other.dangerHover),
      dangerPressed: c(dangerPressed, other.dangerPressed),
      dangerDisabled: c(dangerDisabled, other.dangerDisabled),
      dangerBg: c(dangerBg, other.dangerBg),
      appBgStops: cs(appBgStops, other.appBgStops),
      sidebarBgStops: cs(sidebarBgStops, other.sidebarBgStops),
      cardBgStops: cs(cardBgStops, other.cardBgStops),
      cardHoverBgStops: cs(cardHoverBgStops, other.cardHoverBgStops),
      accentGradientStops: cs(accentGradientStops, other.accentGradientStops),
      accentGradientHoverStops: cs(accentGradientHoverStops, other.accentGradientHoverStops),
      heroBgStops: cs(heroBgStops, other.heroBgStops),
      heroStops: ds(heroStops, other.heroStops),
      cardShadow: ss(cardShadow, other.cardShadow),
      liftShadow: ss(liftShadow, other.liftShadow),
      accentGlow: ss(accentGlow, other.accentGlow),
    );
  }
}
