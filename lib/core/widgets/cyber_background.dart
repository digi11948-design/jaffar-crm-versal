import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../config/app_theme.dart';

class CyberBackground extends StatefulWidget {
  final Widget child;
  const CyberBackground({super.key, required this.child});

  @override
  State<CyberBackground> createState() => _CyberBackgroundState();
}

class _CyberBackgroundState extends State<CyberBackground> {
  double _mouseX = 0;
  double _mouseY = 0;

  @override
  Widget build(BuildContext context) {
    if (!AppThemes.current.isDark) return widget.child; // Light mode mein background nahi

    return MouseRegion(
      onHover: (event) {
        setState(() {
          _mouseX = (event.position.dx - MediaQuery.of(context).size.width / 2) * 0.0005;
          _mouseY = (event.position.dy - MediaQuery.of(context).size.height / 2) * 0.0005;
        });
      },
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _CyberBackgroundPainter(mouseX: _mouseX, mouseY: _mouseY),
              ),
            ),
          ),
          widget.child,
        ],
      ),
    );
  }
}

class _CyberBackgroundPainter extends CustomPainter {
  final double mouseX;
  final double mouseY;

  _CyberBackgroundPainter({required this.mouseX, required this.mouseY});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.7, size.height * 0.3);

    final spherePaint = Paint()
      ..color = AppThemes.current.tealHighlight.withValues(alpha: 0.1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(mouseX * 2); // Sirf mouse se ghoomega

    for (int i = 0; i < 5; i++) {
      canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: 300, height: 100 + i * 40), spherePaint);
    }
    canvas.restore();

    final ringPaint = Paint()
      ..color = AppThemes.current.goldLight.withValues(alpha: 0.6)
      ..style = PaintingStyle.fill;

    final particleCount = 60;
    for (int i = 0; i < particleCount; i++) {
      final angle = (i / particleCount) * math.pi * 2 + (mouseX * 3);
      final radius = 180 + math.sin(angle * 3 + mouseY * 3) * 20;
      final x = center.dx + math.cos(angle) * radius;
      final y = center.dy + math.sin(angle) * radius * 0.4;

      canvas.drawCircle(Offset(x, y), 2, ringPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _CyberBackgroundPainter old) => true;
}