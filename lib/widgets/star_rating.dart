import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_motion.dart';

class StarRating extends StatelessWidget {
  final int rating;
  final ValueChanged<int>? onChanged;
  final double size;

  const StarRating({
    super.key,
    required this.rating,
    this.onChanged,
    this.size = 24,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var star = 1; star <= 5; star++) _buildStar(context, star),
      ],
    );
  }

  Widget _buildStar(BuildContext context, int star) {
    final icon = Icon(
      star <= rating ? Icons.star_rounded : Icons.star_outline_rounded,
      color: context.appColors.gold,
      size: size,
    );

    // onChanged yoksa yıldızlar sadece gösterilir, dokunulamaz.
    if (onChanged == null) return icon;

    // Seçilen yıldız kısa bir "pop" yapar: 1.0 → 1.3 → 1.0. Anahtar
    // puana bağlı olduğundan her seçimde animasyon yeniden başlar.
    final popping = star == rating && !AppMotion.reduced(context);
    return IconButton(
      tooltip: '$star yıldız',
      onPressed: () => onChanged!(star),
      icon: popping
          ? TweenAnimationBuilder<double>(
              key: ValueKey(rating),
              tween: Tween(begin: 0, end: 1),
              duration: AppMotion.medium,
              builder: (context, t, child) => Transform.scale(
                scale: 1 + 0.3 * math.sin(math.pi * t),
                child: child,
              ),
              child: icon,
            )
          : icon,
    );
  }
}
