import 'package:flutter/material.dart';

/// `−  3  +` şeklinde küçük sayaç. En düşük değer 0.
class Counter extends StatelessWidget {
  final int value;
  final ValueChanged<int> onChanged;

  /// false ise + pasif olur (ör. asist sınırına gelindiyse).
  final bool canIncrement;

  /// Ekran okuyucu ve basılı tutunca görünen ipucu için, ör. "Gol".
  final String label;

  const Counter({
    super.key,
    required this.value,
    required this.onChanged,
    required this.label,
    this.canIncrement = true,
  });

  @override
  Widget build(BuildContext context) {
    // Hızlı giriş için büyük dokunma alanı: en az 40x40.
    const buttonSize = BoxConstraints.tightFor(width: 40, height: 40);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton.filledTonal(
          constraints: buttonSize,
          padding: EdgeInsets.zero,
          iconSize: 20,
          tooltip: '$label azalt',
          onPressed: value > 0 ? () => onChanged(value - 1) : null,
          icon: const Icon(Icons.remove),
        ),
        SizedBox(
          width: 28,
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
        ),
        IconButton.filledTonal(
          constraints: buttonSize,
          padding: EdgeInsets.zero,
          iconSize: 20,
          tooltip: '$label artır',
          onPressed: canIncrement ? () => onChanged(value + 1) : null,
          icon: const Icon(Icons.add),
        ),
      ],
    );
  }
}
