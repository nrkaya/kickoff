import 'package:flutter/material.dart';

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
        for (var star = 1; star <= 5; star++) _buildStar(star),
      ],
    );
  }

  Widget _buildStar(int star) {
    final icon = Icon(
      star <= rating ? Icons.star : Icons.star_border,
      color: Colors.amber,
      size: size,
    );

    // onChanged yoksa yıldızlar sadece gösterilir, dokunulamaz.
    if (onChanged == null) return icon;

    return IconButton(
      icon: icon,
      onPressed: () => onChanged!(star),
    );
  }
}
