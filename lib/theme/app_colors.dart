import 'package:flutter/material.dart';

/// Uygulamanın bütün renkleri. Ekranlar renkleri buradan okur
/// (`context.appColors`), kendi renk kodlarını yazmaz.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  /// Ekran zemini.
  final Color background;

  /// Kartlar.
  final Color surface;

  /// Kart içi alanlar, sayaçlar.
  final Color surfaceHigh;

  /// İnce kart kenarlığı.
  final Color outline;

  /// Ana buton, seçili sekme, vurgular.
  final Color accent;

  /// Ana buton yazısı.
  final Color onAccent;
  final Color textPrimary;

  /// İkincil metin, `#10` numaraları.
  final Color textMuted;

  /// Takımlar.
  final Color red;
  final Color blue;

  /// Takım rengi zeminli alanlardaki yazı.
  final Color onTeam;

  /// Kaleci ve 1. sıra.
  final Color gold;

  /// Altın zeminli alanlardaki yazı.
  final Color onGold;

  /// Dikkat noktası (ör. kayıtlı maçla kadro farklı).
  final Color warning;

  /// 2. ve 3. sıra rozetleri.
  final Color silver;
  final Color bronze;

  /// Saha çizimi (iki temada aynı).
  final Color pitchOutside;
  final Color pitchGrassLight;
  final Color pitchGrassDark;
  final Color pitchLine;

  /// Sahadaki rozetlerin yumuşak gölgesi ve ad zemini.
  final Color tokenShadow;
  final Color tokenLabelBackground;

  const AppColors({
    required this.background,
    required this.surface,
    required this.surfaceHigh,
    required this.outline,
    required this.accent,
    required this.onAccent,
    required this.textPrimary,
    required this.textMuted,
    required this.red,
    required this.blue,
    required this.onTeam,
    required this.gold,
    required this.onGold,
    required this.warning,
    required this.silver,
    required this.bronze,
    required this.pitchOutside,
    required this.pitchGrassLight,
    required this.pitchGrassDark,
    required this.pitchLine,
    required this.tokenShadow,
    required this.tokenLabelBackground,
  });

  static const dark = AppColors(
    background: Color(0xFF0D1310),
    surface: Color(0xFF161F1A),
    surfaceHigh: Color(0xFF1F2A24),
    outline: Color(0x12FFFFFF), // beyaz %7
    accent: Color(0xFF2EE59D),
    onAccent: Color(0xFF04130C),
    textPrimary: Color(0xFFF2F5F3),
    textMuted: Color(0xFF8A9A91),
    red: Color(0xFFFF4D5A),
    blue: Color(0xFF3D8BFF),
    onTeam: Color(0xFFFFFFFF),
    gold: Color(0xFFFFC83D),
    onGold: Color(0xFF1F1600),
    warning: Color(0xFFFF8A3D),
    silver: Color(0xFFC9D1D9),
    bronze: Color(0xFFD08B54),
    pitchOutside: Color(0xFF1E5631),
    pitchGrassLight: Color(0xFF3F9A4D),
    pitchGrassDark: Color(0xFF358A43),
    pitchLine: Color(0xE6FFFFFF),
    tokenShadow: Color(0x40000000),
    tokenLabelBackground: Color(0x99000000),
  );

  static const light = AppColors(
    background: Color(0xFFF3F6F4),
    surface: Color(0xFFFFFFFF),
    surfaceHigh: Color(0xFFE9EFEB),
    outline: Color(0x14000000), // siyah %8
    accent: Color(0xFF12B76A),
    onAccent: Color(0xFFFFFFFF),
    textPrimary: Color(0xFF0D1310),
    textMuted: Color(0xFF5E6B64),
    red: Color(0xFFE5384A),
    blue: Color(0xFF2563EB),
    onTeam: Color(0xFFFFFFFF),
    gold: Color(0xFFE0A800),
    onGold: Color(0xFF1F1600),
    warning: Color(0xFFE8650A),
    silver: Color(0xFFC9D1D9),
    bronze: Color(0xFFD08B54),
    pitchOutside: Color(0xFF1E5631),
    pitchGrassLight: Color(0xFF3F9A4D),
    pitchGrassDark: Color(0xFF358A43),
    pitchLine: Color(0xE6FFFFFF),
    tokenShadow: Color(0x33000000),
    tokenLabelBackground: Color(0x99000000),
  );

  /// 'red' ya da 'blue' takımın rengi.
  Color team(String team) => team == 'red' ? red : blue;

  @override
  AppColors copyWith({
    Color? background,
    Color? surface,
    Color? surfaceHigh,
    Color? outline,
    Color? accent,
    Color? onAccent,
    Color? textPrimary,
    Color? textMuted,
    Color? red,
    Color? blue,
    Color? onTeam,
    Color? gold,
    Color? onGold,
    Color? warning,
    Color? silver,
    Color? bronze,
    Color? pitchOutside,
    Color? pitchGrassLight,
    Color? pitchGrassDark,
    Color? pitchLine,
    Color? tokenShadow,
    Color? tokenLabelBackground,
  }) {
    return AppColors(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceHigh: surfaceHigh ?? this.surfaceHigh,
      outline: outline ?? this.outline,
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
      textPrimary: textPrimary ?? this.textPrimary,
      textMuted: textMuted ?? this.textMuted,
      red: red ?? this.red,
      blue: blue ?? this.blue,
      onTeam: onTeam ?? this.onTeam,
      gold: gold ?? this.gold,
      onGold: onGold ?? this.onGold,
      warning: warning ?? this.warning,
      silver: silver ?? this.silver,
      bronze: bronze ?? this.bronze,
      pitchOutside: pitchOutside ?? this.pitchOutside,
      pitchGrassLight: pitchGrassLight ?? this.pitchGrassLight,
      pitchGrassDark: pitchGrassDark ?? this.pitchGrassDark,
      pitchLine: pitchLine ?? this.pitchLine,
      tokenShadow: tokenShadow ?? this.tokenShadow,
      tokenLabelBackground: tokenLabelBackground ?? this.tokenLabelBackground,
    );
  }

  @override
  AppColors lerp(AppColors? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppColors(
      background: mix(background, other.background),
      surface: mix(surface, other.surface),
      surfaceHigh: mix(surfaceHigh, other.surfaceHigh),
      outline: mix(outline, other.outline),
      accent: mix(accent, other.accent),
      onAccent: mix(onAccent, other.onAccent),
      textPrimary: mix(textPrimary, other.textPrimary),
      textMuted: mix(textMuted, other.textMuted),
      red: mix(red, other.red),
      blue: mix(blue, other.blue),
      onTeam: mix(onTeam, other.onTeam),
      gold: mix(gold, other.gold),
      onGold: mix(onGold, other.onGold),
      warning: mix(warning, other.warning),
      silver: mix(silver, other.silver),
      bronze: mix(bronze, other.bronze),
      pitchOutside: mix(pitchOutside, other.pitchOutside),
      pitchGrassLight: mix(pitchGrassLight, other.pitchGrassLight),
      pitchGrassDark: mix(pitchGrassDark, other.pitchGrassDark),
      pitchLine: mix(pitchLine, other.pitchLine),
      tokenShadow: mix(tokenShadow, other.tokenShadow),
      tokenLabelBackground: mix(
        tokenLabelBackground,
        other.tokenLabelBackground,
      ),
    );
  }
}

extension AppColorsContext on BuildContext {
  /// Temadaki uygulama renkleri.
  AppColors get appColors => Theme.of(this).extension<AppColors>()!;
}
