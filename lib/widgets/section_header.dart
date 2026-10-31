import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../utils/initials.dart';

/// Küçük, büyük harfli, harf aralıklı bölüm başlığı: "KALECİLER".
class SectionHeader extends StatelessWidget {
  final String text;
  final EdgeInsetsGeometry padding;

  const SectionHeader(
    this.text, {
    super.key,
    this.padding = const EdgeInsets.fromLTRB(16, 24, 16, 8),
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Text(
        turkishUpperCase(text),
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: context.appColors.textMuted,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.4,
        ),
      ),
    );
  }
}
