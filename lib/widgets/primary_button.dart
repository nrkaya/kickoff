import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../utils/initials.dart';
import 'press_scale.dart';

/// Ana buton: tam genişlik, 56 yükseklik, büyük harf yazı.
///
/// [loading] true iken yazının yerine küçük bir dönen gösterge çıkar ve
/// buton basılamaz. [loadingLabel] verilirse göstergenin yanında yazar,
/// [loadingIndicator] ile gösterge değiştirilebilir.
class PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final String? loadingLabel;
  final Widget? loadingIndicator;

  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.loadingLabel,
    this.loadingIndicator,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    final Widget content;
    if (loading) {
      final indicator =
          loadingIndicator ??
          SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: colors.onAccent,
            ),
          );
      content = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          indicator,
          if (loadingLabel != null) ...[
            const SizedBox(width: 10),
            Text(turkishUpperCase(loadingLabel!)),
          ],
        ],
      );
    } else {
      content = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon), const SizedBox(width: 8)],
          Flexible(
            child: Text(
              turkishUpperCase(label),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      );
    }

    return PressScale(
      enabled: onPressed != null && !loading,
      child: SizedBox(
        width: double.infinity,
        child: FilledButton(
          onPressed: loading ? () {} : onPressed,
          child: content,
        ),
      ),
    );
  }
}
