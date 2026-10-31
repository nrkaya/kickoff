import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../theme/app_motion.dart';

/// Liste ilk yüklendiğinde satırlar sırayla belirir: hafif aşağıdan kayarak
/// ve görünür olarak. Sadece ilk 12 satıra uygulanır.
class StaggeredEntry extends StatelessWidget {
  /// Satırın listedeki sırası.
  final int index;
  final Widget child;

  const StaggeredEntry({super.key, required this.index, required this.child});

  static const _maxAnimated = 12;
  static const _interval = Duration(milliseconds: 35);

  @override
  Widget build(BuildContext context) {
    if (index >= _maxAnimated || AppMotion.reduced(context)) return child;

    return child
        .animate(delay: _interval * index)
        .fadeIn(duration: AppMotion.medium)
        .move(
          begin: const Offset(0, 12),
          end: Offset.zero,
          duration: AppMotion.medium,
          curve: Curves.easeOutCubic,
        );
  }
}
