import 'package:flutter/material.dart';

import '../utils/theme.dart';

/// Animated AR-style corner brackets + sweeping scan line drawn over the camera preview.
class Reticle extends StatefulWidget {
  final bool locked; // green when a label has been identified
  const Reticle({super.key, this.locked = false});
  @override
  State<Reticle> createState() => _ReticleState();
}

class _ReticleState extends State<Reticle> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat(reverse: true);
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, __) => CustomPaint(
            size: Size.infinite,
            painter: _ReticlePainter(_c.value, widget.locked ? AppColors.low : AppColors.cyan),
          ),
        ),
      );
}

class _ReticlePainter extends CustomPainter {
  final double t;
  final Color color;
  _ReticlePainter(this.t, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromCenter(center: size.center(Offset.zero), width: size.width * 0.82, height: size.height * 0.28);
    final p = Paint()
      ..color = color
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    const l = 30.0;
    for (final c in [rect.topLeft, rect.topRight, rect.bottomLeft, rect.bottomRight]) {
      final dx = c.dx == rect.left ? 1.0 : -1.0, dy = c.dy == rect.top ? 1.0 : -1.0;
      canvas.drawLine(c, c + Offset(dx * l, 0), p);
      canvas.drawLine(c, c + Offset(0, dy * l), p);
    }
    final y = rect.top + rect.height * t;
    canvas.drawLine(
        Offset(rect.left + 8, y),
        Offset(rect.right - 8, y),
        Paint()
          ..shader = LinearGradient(colors: [color.withOpacity(0), color, color.withOpacity(0)])
              .createShader(Rect.fromLTWH(rect.left, y, rect.width, 1))
          ..strokeWidth = 2.5);
  }

  @override
  bool shouldRepaint(covariant _ReticlePainter old) => old.t != t || old.color != color;
}
