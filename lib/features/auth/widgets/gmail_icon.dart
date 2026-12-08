import 'package:flutter/material.dart';

/// Vector CustomPainter rendering the multicolor Gmail "M" envelope mark.
class GmailIcon extends StatelessWidget {
  final double size;

  const GmailIcon({super.key, this.size = 20});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _GmailIconPainter(),
      ),
    );
  }
}

class _GmailIconPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 24.0;
    final sy = size.height / 24.0;

    Offset p(double x, double y) => Offset(x * sx, y * sy);

    // #4285F4 Blue — left pillar
    final bluePaint = Paint()..color = const Color(0xFF4285F4);
    final bluePath = Path()
      ..moveTo(2.0 * sx, 8.6 * sy)
      ..lineTo(6.5 * sx, 12.0 * sy)
      ..lineTo(6.5 * sx, 19.5 * sy)
      ..lineTo(3.6 * sx, 19.5 * sy)
      ..quadraticBezierTo(2.0 * sx, 19.5 * sy, 2.0 * sx, 17.9 * sy)
      ..close();
    canvas.drawPath(bluePath, bluePaint);

    // #34A853 Green — right pillar
    final greenPaint = Paint()..color = const Color(0xFF34A853);
    final greenPath = Path()
      ..moveTo(17.5 * sx, 12.0 * sy)
      ..lineTo(22.0 * sx, 8.6 * sy)
      ..lineTo(22.0 * sx, 17.9 * sy)
      ..quadraticBezierTo(22.0 * sx, 19.5 * sy, 20.4 * sx, 19.5 * sy)
      ..lineTo(17.5 * sx, 19.5 * sy)
      ..close();
    canvas.drawPath(greenPath, greenPaint);

    // #EA4335 Red — left shoulder + center M fold
    final redPaint = Paint()..color = const Color(0xFFEA4335);
    final redPath = Path()
      ..moveTo(2.0 * sx, 8.6 * sy)
      ..lineTo(2.0 * sx, 7.0 * sy)
      ..cubicTo(
        p(2.0, 4.9).dx,
        p(2.0, 4.9).dy,
        p(4.4, 3.8).dx,
        p(4.4, 3.8).dy,
        p(6.1, 5.1).dx,
        p(6.1, 5.1).dy,
      )
      ..lineTo(12.0 * sx, 9.6 * sy)
      ..lineTo(17.5 * sx, 5.4 * sy)
      ..lineTo(17.5 * sx, 12.0 * sy)
      ..lineTo(12.0 * sx, 16.2 * sy)
      ..lineTo(6.5 * sx, 12.0 * sy)
      ..close();
    canvas.drawPath(redPath, redPaint);

    // #FBBC05 Yellow — top-right fold
    final yellowPaint = Paint()..color = const Color(0xFFFBBC05);
    final yellowPath = Path()
      ..moveTo(17.5 * sx, 5.4 * sy)
      ..lineTo(17.9 * sx, 5.1 * sy)
      ..cubicTo(
        p(19.6, 3.8).dx,
        p(19.6, 3.8).dy,
        p(22.0, 4.9).dx,
        p(22.0, 4.9).dy,
        p(22.0, 7.0).dx,
        p(22.0, 7.0).dy,
      )
      ..lineTo(22.0 * sx, 8.6 * sy)
      ..lineTo(17.5 * sx, 12.0 * sy)
      ..close();
    canvas.drawPath(yellowPath, yellowPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
