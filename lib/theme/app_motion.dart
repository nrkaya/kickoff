import 'package:flutter/widgets.dart';

/// Animasyon süreleri. Uygulama hızlı hissettirsin: 150–400 ms.
class AppMotion {
  static const fast = Duration(milliseconds: 150);
  static const medium = Duration(milliseconds: 250);
  static const slow = Duration(milliseconds: 400);

  /// Telefonda animasyonlar kapatıldıysa dekoratif animasyonlar atlanır.
  static bool reduced(BuildContext context) =>
      MediaQuery.of(context).disableAnimations;

  /// Animasyonlar kapalıysa sıfır, değilse [duration].
  static Duration of(BuildContext context, Duration duration) =>
      reduced(context) ? Duration.zero : duration;
}
