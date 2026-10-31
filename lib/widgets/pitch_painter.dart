import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Dikey futbol sahası çizer. Ölçüler gerçek saha oranlarından
/// (68 m x 105 m) alınır, her şey saha genişliğine oranlıdır.
///
/// [halfOnly] true ise sadece kendi yarı saha çizilir: kale altta,
/// orta çizgi üstte.
class PitchPainter extends CustomPainter {
  final bool halfOnly;

  const PitchPainter({this.halfOnly = false});

  /// Bu oranlarla `AspectRatio` içinde kullanılmalı (genişlik / yükseklik).
  static const double fullAspectRatio = 0.66;
  static const double halfAspectRatio = 1.3;

  static const _outsideColor = Color(0xFF1E5631); // saha dışı, koyu yeşil
  static const _lightGrass = Color(0xFF3F9A4D);
  static const _darkGrass = Color(0xFF358A43);
  static const _lineColor = Color(0xE6FFFFFF); // hafif saydam beyaz

  // Gerçek sahaya göre oranlar.
  static const _penaltyAreaWidth = 40.32 / 68;
  static const _penaltyAreaDepth = 16.5 / 105;
  static const _goalAreaWidth = 18.32 / 68;
  static const _goalAreaDepth = 5.5 / 105;
  static const _goalWidth = 7.32 / 68;
  static const _centerCircleRadius = 9.15 / 68;

  /// Tam sahadaki şerit sayısı. Yarı sahada bunun yarısı görünür.
  static const _stripeCount = 10;

  /// Saha çizgilerinin (dış çizgi) içindeki alan. Oyuncu konumları da
  /// bu alana göre hesaplanır.
  static Rect fieldRect(Size size) {
    final margin = size.width * 0.04;
    return Rect.fromLTRB(
      margin,
      margin,
      size.width - margin,
      size.height - margin,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final field = fieldRect(size);
    final margin = field.left;

    // 1. Saha dışı zemin
    canvas.drawRect(Offset.zero & size, Paint()..color = _outsideColor);

    // 2. Biçilmiş çim şeritleri. Yarı sahada orta çizginin üstünde
    // rakip yarının bir kısmı da görünsün diye şeritler en üste kadar uzar.
    _drawStripes(canvas, field, top: halfOnly ? 0 : field.top);

    // 3. Çizgiler
    final line = Paint()
      ..color = _lineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.008;
    final dot = Paint()..color = _lineColor;

    // Yarı sahada da ölçüler tam saha boyuna göre hesaplanır.
    final fullHeight = halfOnly ? field.height * 2 : field.height;
    final circleRadius = field.width * _centerCircleRadius;
    final spotRadius = line.strokeWidth * 1.3;

    canvas.drawRect(field, line);

    if (halfOnly) {
      // Üst kenar orta çizgidir. Orta yuvarlağın sadece alt yarısı görünür.
      final center = Offset(field.center.dx, field.top);
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: circleRadius),
        0,
        math.pi,
        false,
        line,
      );
      canvas.drawCircle(center, spotRadius, dot);
    } else {
      canvas.drawLine(field.centerLeft, field.centerRight, line);
      canvas.drawCircle(field.center, circleRadius, line);
      canvas.drawCircle(field.center, spotRadius, dot);
      _drawGoalEnd(canvas, field, fullHeight, margin, line, atTop: true);
    }
    _drawGoalEnd(canvas, field, fullHeight, margin, line, atTop: false);
  }

  void _drawStripes(Canvas canvas, Rect field, {required double top}) {
    final stripeHeight =
        (halfOnly ? field.height * 2 : field.height) / _stripeCount;

    // Şeritler kale çizgisinden (alttan) yukarı doğru dizilir.
    for (var i = 0; ; i++) {
      final bottom = field.bottom - i * stripeHeight;
      if (bottom <= top) break;
      canvas.drawRect(
        Rect.fromLTRB(
          field.left,
          math.max(top, bottom - stripeHeight),
          field.right,
          bottom,
        ),
        Paint()..color = i.isEven ? _lightGrass : _darkGrass,
      );
    }
  }

  /// Bir kale tarafını çizer: ceza sahası, kale alanı ve kale.
  void _drawGoalEnd(
    Canvas canvas,
    Rect field,
    double fullHeight,
    double margin,
    Paint line, {
    required bool atTop,
  }) {
    final penaltyWidth = field.width * _penaltyAreaWidth;
    final penaltyDepth = fullHeight * _penaltyAreaDepth;
    final goalAreaWidth = field.width * _goalAreaWidth;
    final goalAreaDepth = fullHeight * _goalAreaDepth;
    final goalWidth = field.width * _goalWidth;
    final goalDepth = margin * 0.7; // saha dışına hafif taşar

    // Kale çizgisinden sahanın içine doğru bir dikdörtgen.
    Rect inside(double width, double depth) => Rect.fromLTWH(
      field.center.dx - width / 2,
      atTop ? field.top : field.bottom - depth,
      width,
      depth,
    );

    canvas.drawRect(inside(penaltyWidth, penaltyDepth), line);
    canvas.drawRect(inside(goalAreaWidth, goalAreaDepth), line);
    canvas.drawRect(
      Rect.fromLTWH(
        field.center.dx - goalWidth / 2,
        atTop ? field.top - goalDepth : field.bottom,
        goalWidth,
        goalDepth,
      ),
      line,
    );
  }

  @override
  bool shouldRepaint(PitchPainter oldDelegate) =>
      oldDelegate.halfOnly != halfOnly;
}
