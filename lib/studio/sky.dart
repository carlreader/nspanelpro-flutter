import 'dart:math' as math;

import 'package:flutter/material.dart';

/// A drawn sky for a Home Assistant weather condition: a gradient, a sun or
/// clouds, and rain or snow when it is falling. Flat shapes, no blur, painted
/// once per condition and cached by the RepaintBoundary around it.
class Sky extends StatelessWidget {
  const Sky({super.key, required this.condition, this.dim = 0});
  final String condition;

  /// A black wash over the whole sky, 0 to 1, so text on top stays readable.
  final double dim;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      painter: _SkyPainter(condition, dim),
      size: Size.infinite,
    ),
  );
}

class _SkyPainter extends CustomPainter {
  const _SkyPainter(this.condition, this.dim);
  final String condition;
  final double dim;

  static const _wet = {'rainy', 'pouring', 'lightning-rainy', 'hail'};
  static const _snow = {'snowy', 'snowy-rainy'};
  static const _clear = {'sunny', 'clear-night', 'partlycloudy', 'windy'};

  @override
  void paint(Canvas canvas, Size size) {
    final all = Offset.zero & size;
    final night = condition == 'clear-night';
    final clear = _clear.contains(condition);
    final colors = night
        ? const [Color(0xFF1B2440), Color(0xFF0C1020)]
        : clear
        ? const [Color(0xFF3E6CA3), Color(0xFF1B2D47)]
        : const [Color(0xFF5B6B7E), Color(0xFF1F252E)];
    canvas.drawRect(
      all,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: colors,
        ).createShader(all),
    );

    final unit = size.shortestSide;
    if (condition == 'sunny' || condition == 'partlycloudy') {
      final c = Offset(size.width * 0.74, size.height * 0.30);
      final r = unit * 0.42;
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = const RadialGradient(
            colors: [Color(0xFFFFE9A8), Color(0xFFF2B544), Color(0x00F2B544)],
            stops: [0, 0.42, 1],
          ).createShader(Rect.fromCircle(center: c, radius: r)),
      );
    }
    if (night) {
      canvas.drawCircle(
        Offset(size.width * 0.76, size.height * 0.28),
        unit * 0.12,
        Paint()..color = const Color(0xFFE6ECF8),
      );
    }

    void cloud(double x, double y, double scale, Color color) {
      final p = Paint()..color = color;
      final s = unit * scale / 86;
      final o = Offset(size.width * x, size.height * y);
      canvas.drawCircle(o + Offset(22 * s, 24 * s), 14 * s, p);
      canvas.drawCircle(o + Offset(42 * s, 16 * s), 18 * s, p);
      canvas.drawCircle(o + Offset(64 * s, 24 * s), 14 * s, p);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(o.dx + 22 * s, o.dy + 22 * s, 42 * s, 16 * s),
          Radius.circular(8 * s),
        ),
        p,
      );
    }

    if (condition == 'partlycloudy') {
      cloud(0.10, 0.36, 0.62, const Color(0xC0A9B6C6));
    } else if (!clear) {
      cloud(0.44, -0.06, 0.92, const Color(0x8C8A98A9));
      cloud(-0.10, 0.10, 0.80, const Color(0x73A3AFBD));
      cloud(0.50, 0.30, 0.62, const Color(0x52B8C2CE));
      cloud(-0.04, 0.40, 0.52, const Color(0x4793A0B0));
    }

    if (_wet.contains(condition) || _snow.contains(condition)) {
      final rnd = math.Random(7);
      final snow = _snow.contains(condition);
      final p = Paint()
        ..color = snow ? const Color(0xB3FFFFFF) : const Color(0x8CBFDCFF)
        ..strokeWidth = math.max(1.5, unit * 0.006)
        ..strokeCap = StrokeCap.round;
      final n = condition == 'pouring' ? 46 : 28;
      for (var i = 0; i < n; i++) {
        final x = rnd.nextDouble() * size.width;
        final y = size.height * (0.30 + rnd.nextDouble() * 0.70);
        if (snow) {
          canvas.drawCircle(Offset(x, y), math.max(1.5, unit * 0.008), p);
        } else {
          final len = unit * 0.05;
          canvas.drawLine(Offset(x, y), Offset(x - len * 0.35, y + len), p);
        }
      }
    }

    if (dim > 0) {
      canvas.drawRect(
        all,
        Paint()..color = Colors.black.withValues(alpha: dim.clamp(0.0, 1.0)),
      );
    }
  }

  @override
  bool shouldRepaint(_SkyPainter old) =>
      old.condition != condition || old.dim != dim;
}
