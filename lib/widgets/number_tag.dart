import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Forma numarası etiketi: `#10`, soluk renkte.
class NumberTag extends StatelessWidget {
  final int number;

  /// Yanındaki metnin boyutu. Verilmezse çevredeki yazı boyutu kullanılır.
  final double? fontSize;

  const NumberTag(this.number, {super.key, this.fontSize});

  @override
  Widget build(BuildContext context) {
    final size = fontSize ?? DefaultTextStyle.of(context).style.fontSize ?? 14;
    return Text(
      '#$number',
      style: AppTheme.condensed(
        // Dar yazı tipi biraz küçük durur; yanındaki metne denk gelsin.
        fontSize: size * 1.1,
        fontWeight: FontWeight.w600,
        color: context.appColors.textMuted,
      ),
    );
  }
}

/// "Ahmet #10": isim ve yanında soluk forma numarası. Uzun isim kısalır,
/// numara her zaman görünür.
class NameWithNumber extends StatelessWidget {
  final String name;

  /// 0 ise numara gösterilmez (ör. numarası bilinmeyen eski kayıt).
  final int number;
  final TextStyle? style;

  /// Oyuncu sonradan silindiyse isim soluk görünür, yanında "(silindi)"
  /// yazar.
  final bool deleted;

  const NameWithNumber({
    super.key,
    required this.name,
    required this.number,
    this.style,
    this.deleted = false,
  });

  @override
  Widget build(BuildContext context) {
    final muted = context.appColors.textMuted;
    var textStyle = DefaultTextStyle.of(context).style.merge(style);
    if (deleted) textStyle = textStyle.copyWith(color: muted);
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Flexible(
          child: Text(
            name,
            style: textStyle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (number > 0) ...[
          const SizedBox(width: 6),
          NumberTag(number, fontSize: textStyle.fontSize),
        ],
        if (deleted) ...[
          const SizedBox(width: 6),
          Text(
            '(silindi)',
            style: textStyle.copyWith(
              fontSize: (textStyle.fontSize ?? 14) * 0.85,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ],
    );
  }
}
