import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Sahadaki oyuncu rozeti: takım renginde bir daire ve altında ilk ad.
class PlayerToken extends StatelessWidget {
  /// Dairenin içindeki yazı: forma numarası ya da baş harfler.
  final String label;

  /// Oyuncunun tam adı. Altta sadece ilk adı gösterilir.
  final String name;
  final Color teamColor;
  final bool isGoalkeeper;

  /// Takımda kaleci yokken kaleye geçen oyuncu. Adının altında
  /// "(kaleci)" yazar.
  final bool isStandInGoalkeeper;

  /// Köşede küçük nokta: bu maçta kendi numarasından farklı numarayla
  /// oynuyor.
  final bool marked;

  /// Dairenin çapı: tam sahada 38, yarı sahada 52.
  final double size;

  const PlayerToken({
    super.key,
    required this.label,
    required this.name,
    required this.teamColor,
    this.isGoalkeeper = false,
    this.isStandInGoalkeeper = false,
    this.marked = false,
    this.size = 38,
  });

  /// İlk ad, en fazla 10 karakter. Uzunsa sonuna "…" eklenir.
  static String shortFirstName(String name) {
    final first = name.trim().split(RegExp(r'\s+')).first;
    if (first.runes.length <= 10) return first;
    return '${String.fromCharCodes(first.runes.take(10))}…';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    // Kaleci altın zeminli; takım rengi kenarlıkta görünür.
    final fillColor = isGoalkeeper ? colors.gold : teamColor;
    final textColor = isGoalkeeper ? colors.onGold : colors.onTeam;
    final borderColor = isGoalkeeper ? teamColor : colors.onTeam;

    final circle = Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.15),
      decoration: BoxDecoration(
        color: fillColor,
        shape: BoxShape.circle,
        border: Border.all(color: borderColor, width: size * 0.07),
        // Yumuşak gölge.
        boxShadow: [
          BoxShadow(
            color: colors.tokenShadow,
            blurRadius: size * 0.35,
            offset: Offset(0, size * 0.08),
          ),
        ],
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          label,
          style: AppTheme.condensed(
            color: textColor,
            fontWeight: FontWeight.w800,
            fontSize: size * 0.48,
          ),
        ),
      ),
    );

    return SizedBox(
      // Sabit genişlik: rozet sahaya yerleştirilirken ortalaması kolay olsun.
      width: size * 2.4,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (marked)
            Stack(
              clipBehavior: Clip.none,
              children: [
                circle,
                Positioned(
                  top: 0,
                  right: 0,
                  child: Container(
                    width: size * 0.26,
                    height: size * 0.26,
                    decoration: BoxDecoration(
                      color: colors.gold,
                      shape: BoxShape.circle,
                      border: Border.all(color: colors.surface, width: 1.5),
                    ),
                  ),
                ),
              ],
            )
          else
            circle,
          SizedBox(height: size * 0.08),
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: size * 0.16,
              vertical: size * 0.03,
            ),
            decoration: BoxDecoration(
              color: colors.tokenLabelBackground,
              borderRadius: BorderRadius.circular(size),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  shortFirstName(name),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: colors.onTeam, fontSize: size * 0.26),
                ),
                if (isStandInGoalkeeper)
                  Text(
                    '(kaleci)',
                    style: TextStyle(
                      color: colors.onTeam.withValues(alpha: 0.7),
                      fontSize: size * 0.22,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
