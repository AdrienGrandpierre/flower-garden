import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';

/// Fond crème avec une branche feuillue dessinée en haut à droite (ou, avec
/// [corners], deux petites pousses pâles dans les coins du bas). Les pages
/// placées dedans doivent avoir un `Scaffold` transparent.
class LeafBackground extends StatelessWidget {
  const LeafBackground({super.key, required this.child, this.corners = false});

  final Widget child;
  final bool corners;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.cream,
      child: Stack(
        children: [
          if (corners) ...const [
            Positioned(
              left: 0,
              bottom: 0,
              child: IgnorePointer(
                child: CustomPaint(size: Size(120, 120), painter: _Sprig()),
              ),
            ),
            Positioned(
              right: 0,
              bottom: 0,
              child: IgnorePointer(
                child: CustomPaint(
                  size: Size(120, 120),
                  painter: _Sprig(mirror: true),
                ),
              ),
            ),
          ] else
            const Positioned(
              top: 0,
              right: 0,
              child: IgnorePointer(
                child: CustomPaint(size: Size(170, 110), painter: _Branch()),
              ),
            ),
          Positioned.fill(child: child),
        ],
      ),
    );
  }
}

/// Pousse pâle qui part d'un coin du bas, feuilles en éventail.
class _Sprig extends CustomPainter {
  const _Sprig({this.mirror = false});

  final bool mirror;

  @override
  void paint(Canvas canvas, Size size) {
    final base = Offset(mirror ? size.width - 6 : 6, size.height + 4);
    const angles = [-1.45, -1.1, -0.75, -0.4, -0.1];
    const lengths = [0.85, 0.95, 0.8, 0.7, 0.55];
    for (var i = 0; i < angles.length; i++) {
      _drawLeaf(
        canvas,
        base,
        mirror ? math.pi - angles[i] : angles[i],
        size.height * lengths[i],
        const Color(0xFFB9CFA4),
        0.55,
      );
    }
  }

  @override
  bool shouldRepaint(_Sprig oldDelegate) => mirror != oldDelegate.mirror;
}

void _drawLeaf(
  Canvas canvas,
  Offset base,
  double angle,
  double length,
  Color color,
  double alpha,
) {
  final d = Offset(math.cos(angle), math.sin(angle));
  final n = Offset(-d.dy, d.dx) * (length * 0.36);
  final tip = base + d * length;
  final mid = base + d * (length * 0.5);
  final c1 = mid + n;
  final c2 = mid - n;
  canvas.drawPath(
    Path()
      ..moveTo(base.dx, base.dy)
      ..quadraticBezierTo(c1.dx, c1.dy, tip.dx, tip.dy)
      ..quadraticBezierTo(c2.dx, c2.dy, base.dx, base.dy),
    Paint()..color = color.withValues(alpha: alpha),
  );
  final rib = base + d * (length * 0.85);
  canvas.drawLine(
    base,
    rib,
    Paint()
      ..color = Colors.white.withValues(alpha: 0.35)
      ..strokeWidth = 1.2,
  );
}

class _Branch extends CustomPainter {
  const _Branch();

  static const _colors = [Color(0xFF6E9F55), Color(0xFF9DC27F)];

  @override
  void paint(Canvas canvas, Size size) {
    // Tige quadratique qui part du coin et pousse vers la gauche.
    final p0 = Offset(size.width + 8, -6);
    final p1 = Offset(size.width * 0.72, size.height * 0.5);
    final p2 = Offset(size.width * 0.2, size.height * 0.12);
    Offset at(double t) =>
        p0 * ((1 - t) * (1 - t)) + p1 * (2 * (1 - t) * t) + p2 * (t * t);
    Offset tangent(double t) => (p1 - p0) * (2 * (1 - t)) + (p2 - p1) * (2 * t);

    canvas.drawPath(
      Path()
        ..moveTo(p0.dx, p0.dy)
        ..quadraticBezierTo(p1.dx, p1.dy, p2.dx, p2.dy),
      Paint()
        ..color = const Color(0xFF7FA868).withValues(alpha: 0.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );

    const count = 6;
    for (var i = 0; i < count; i++) {
      final t = 0.1 + i * 0.15;
      final dir = tangent(t).direction + (i.isEven ? -0.95 : 0.95);
      final length = size.height * (0.5 - i * 0.04);
      _drawLeaf(canvas, at(t), dir, length, _colors[i % 2], 0.6 - i * 0.05);
    }
    _drawLeaf(
      canvas,
      p2,
      tangent(1).direction,
      size.height * 0.26,
      _colors[0],
      0.5,
    );
  }

  @override
  bool shouldRepaint(_Branch oldDelegate) => false;
}
