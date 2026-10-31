import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/initials.dart';
import '../utils/turkish.dart';

/// Yuvarlak oyuncu avatarı: baş harfler ve isimden üretilen sabit renk.
/// Kaleciyse sağ altında küçük bir 🧤 rozeti çıkar.
class PlayerAvatar extends StatelessWidget {
  final String name;
  final bool isGoalkeeper;
  final double size;

  const PlayerAvatar({
    super.key,
    required this.name,
    this.isGoalkeeper = false,
    this.size = 44,
  });

  /// İsimden her seferinde aynı çıkan bir sayı. (`String.hashCode`
  /// çalıştırmalar arasında aynı kalmayabilir.)
  static int _stableHash(String text) {
    var hash = 0;
    for (final unit in turkishLowerCase(text.trim()).codeUnits) {
      hash = (hash * 31 + unit) & 0x7fffffff;
    }
    return hash;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    // Zemin ve üstündeki yazı rengi çiftleri: vurgu, mavi, altın, kırmızı ve
    // iki nötr ton.
    final palette = [
      (colors.accent, colors.onAccent),
      (colors.blue, colors.onTeam),
      (colors.gold, colors.onGold),
      (colors.red, colors.onTeam),
      (colors.surfaceHigh, colors.textPrimary),
      (colors.textMuted, colors.background),
    ];
    final (background, foreground) =
        palette[_stableHash(name) % palette.length];

    final circle = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: background, shape: BoxShape.circle),
      child: Text(
        name.trim().isEmpty ? '?' : initials(name),
        style: AppTheme.condensed(
          fontSize: size * 0.42,
          fontWeight: FontWeight.w800,
          color: foreground,
        ),
      ),
    );

    if (!isGoalkeeper) return circle;

    final badge = size * 0.42;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          circle,
          Positioned(
            right: -badge * 0.15,
            bottom: -badge * 0.15,
            child: Container(
              width: badge,
              height: badge,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colors.surface,
                shape: BoxShape.circle,
                border: Border.all(color: colors.gold, width: 1.5),
              ),
              child: Text('🧤', style: TextStyle(fontSize: badge * 0.55)),
            ),
          ),
        ],
      ),
    );
  }
}
