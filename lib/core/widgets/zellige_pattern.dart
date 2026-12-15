import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Subtle vector Moroccan Zellige 8-point star lattice overlay for hero banners & cards.
class ZelligePatternOverlay extends StatelessWidget {
  final Color color;
  final double opacity;
  final double tileSize;

  const ZelligePatternOverlay({
    super.key,
    this.color = Colors.white,
    this.opacity = 0.08,
    this.tileSize = 44,
  });

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomPaint(
        painter: _ZelligePainter(
          color: color.withValues(alpha: opacity),
          tileSize: tileSize,
        ),
        size: Size.infinite,
      ),
    );
  }
}

class _ZelligePainter extends CustomPainter {
  final Color color;
  final double tileSize;

  const _ZelligePainter({required this.color, required this.tileSize});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.05;

    final cols = (size.width / tileSize).ceil() + 1;
    final rows = (size.height / tileSize).ceil() + 1;
    final half = tileSize / 2;
    final r = tileSize * 0.36;

    for (var row = 0; row < rows; row++) {
      for (var col = 0; col < cols; col++) {
        final cx = col * tileSize + (row.isOdd ? half : 0);
        final cy = row * tileSize;

        // 8-point Moroccan star (two overlapping rotated squares)
        final sq1 = Rect.fromCenter(center: Offset(cx, cy), width: r * 1.4, height: r * 1.4);
        canvas.drawRect(sq1, paint);

        canvas.save();
        canvas.translate(cx, cy);
        canvas.rotate(math.pi / 4);
        final sq2 = Rect.fromCenter(center: Offset.zero, width: r * 1.4, height: r * 1.4);
        canvas.drawRect(sq2, paint);
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ZelligePainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.tileSize != tileSize;
}
