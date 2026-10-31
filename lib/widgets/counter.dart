import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme.dart';

/// `−  3  +` şeklinde hap biçimli sayaç. En düşük değer 0.
/// Sayı değişince artışta yukarı, azalışta aşağı kayarak değişir.
class Counter extends StatefulWidget {
  final int value;
  final ValueChanged<int> onChanged;

  /// false ise + pasif olur (ör. asist sınırına gelindiyse).
  final bool canIncrement;

  /// false ise sayaç kilitlidir, + ve − ikisi de pasif olur.
  final bool enabled;

  /// Ekran okuyucu ve basılı tutunca görünen ipucu için, ör. "Gol".
  final String label;

  const Counter({
    super.key,
    required this.value,
    required this.onChanged,
    required this.label,
    this.canIncrement = true,
    this.enabled = true,
  });

  @override
  State<Counter> createState() => _CounterState();
}

class _CounterState extends State<Counter> {
  /// Son değişimin yönü: artış 1, azalış -1.
  int _direction = 1;

  @override
  void didUpdateWidget(Counter oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value) {
      _direction = widget.value > oldWidget.value ? 1 : -1;
    }
  }

  void _change(int delta) {
    HapticFeedback.selectionClick();
    widget.onChanged(widget.value + delta);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    Widget roundButton(IconData icon, String tooltip, VoidCallback? onTap) {
      // Hızlı giriş için büyük dokunma alanı: en az 40x40.
      return IconButton(
        constraints: const BoxConstraints.tightFor(width: 40, height: 40),
        padding: EdgeInsets.zero,
        iconSize: 20,
        tooltip: tooltip,
        style: IconButton.styleFrom(
          shape: const CircleBorder(),
          backgroundColor: colors.surface,
          foregroundColor: colors.textPrimary,
          disabledBackgroundColor: colors.surfaceHigh,
          disabledForegroundColor: colors.textMuted.withValues(alpha: 0.4),
        ),
        onPressed: onTap,
        icon: Icon(icon),
      );
    }

    return Container(
      padding: const EdgeInsets.all(2),
      decoration: ShapeDecoration(
        color: colors.surfaceHigh,
        shape: const StadiumBorder(),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          roundButton(
            Icons.remove,
            '${widget.label} azalt',
            widget.enabled && widget.value > 0 ? () => _change(-1) : null,
          ),
          SizedBox(
            width: 28,
            height: 28,
            child: ClipRect(
              child: AnimatedSwitcher(
                duration: AppMotion.of(context, AppMotion.fast),
                transitionBuilder: (child, animation) {
                  // Yeni sayı artışta alttan, azalışta üstten gelir.
                  final incoming = child.key == ValueKey<int>(widget.value);
                  final from = incoming ? _direction : -_direction;
                  return SlideTransition(
                    position: Tween(
                      begin: Offset(0, 0.8 * from),
                      end: Offset.zero,
                    ).animate(animation),
                    child: FadeTransition(opacity: animation, child: child),
                  );
                },
                child: Text(
                  '${widget.value}',
                  key: ValueKey<int>(widget.value),
                  textAlign: TextAlign.center,
                  style: AppTheme.condensed(
                    fontSize: 22,
                    color: colors.textPrimary,
                  ),
                ),
              ),
            ),
          ),
          roundButton(
            Icons.add,
            '${widget.label} artır',
            widget.enabled && widget.canIncrement ? () => _change(1) : null,
          ),
        ],
      ),
    );
  }
}
