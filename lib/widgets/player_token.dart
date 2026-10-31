import 'package:flutter/material.dart';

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

  /// Dairenin çapı: tam sahada 38, yarı sahada 52.
  final double size;

  const PlayerToken({
    super.key,
    required this.label,
    required this.name,
    required this.teamColor,
    this.isGoalkeeper = false,
    this.isStandInGoalkeeper = false,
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
    // Kaleci sarı zeminli, siyah yazılı; takım rengi kenarlıkta görünür.
    final fillColor = isGoalkeeper ? Colors.yellow.shade600 : teamColor;
    final textColor = isGoalkeeper ? Colors.black : Colors.white;
    final borderColor = isGoalkeeper ? teamColor : Colors.white;

    return SizedBox(
      // Sabit genişlik: rozet sahaya yerleştirilirken ortalaması kolay olsun.
      width: size * 2.4,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: size,
            height: size,
            padding: EdgeInsets.all(size * 0.15),
            decoration: BoxDecoration(
              color: fillColor,
              shape: BoxShape.circle,
              border: Border.all(color: borderColor, width: size * 0.07),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black45,
                  blurRadius: 4,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                style: TextStyle(
                  color: textColor,
                  fontWeight: FontWeight.bold,
                  fontSize: size * 0.4,
                ),
              ),
            ),
          ),
          SizedBox(height: size * 0.08),
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: size * 0.16,
              vertical: size * 0.03,
            ),
            decoration: BoxDecoration(
              color: Colors.black54,
              borderRadius: BorderRadius.circular(size),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  shortFirstName(name),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Colors.white, fontSize: size * 0.26),
                ),
                if (isStandInGoalkeeper)
                  Text(
                    '(kaleci)',
                    style: TextStyle(
                      color: Colors.white70,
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
