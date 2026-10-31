import 'package:flutter/material.dart';

import '../theme/app_motion.dart';

/// Basılınca içeriği hafifçe küçültür, bırakınca geri büyütür.
///
/// Dokunuşları içerideki butona ya da karta bırakır; sadece görünümü
/// değiştirir.
class PressScale extends StatefulWidget {
  final Widget child;
  final bool enabled;

  const PressScale({super.key, required this.child, this.enabled = true});

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _pressed = false;
  Offset? _downPosition;

  void _setPressed(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled || AppMotion.reduced(context)) return widget.child;

    return Listener(
      onPointerDown: (event) {
        _downPosition = event.position;
        _setPressed(true);
      },
      // Parmak kaydırırsa (liste kaydırma) basılı görünüm bırakılır.
      onPointerMove: (event) {
        if (_downPosition != null &&
            (event.position - _downPosition!).distance > 12) {
          _setPressed(false);
        }
      },
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: AnimatedScale(
        scale: _pressed ? 0.96 : 1,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}
