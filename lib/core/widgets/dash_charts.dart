import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../../config/app_theme.dart';
import '../../config/app_theme.dart'; // Theme import


TextPainter _label(String text, Color color, double size,
    {FontWeight weight = FontWeight.w500}) {
  return TextPainter(
    text: TextSpan(
        text: text,
        style: TextStyle(color: color, fontSize: size, fontWeight: weight)),
    textDirection: TextDirection.ltr,
  )..layout();
}

void _dashed(Canvas canvas, Path path, Paint paint,
    {double dash = 6, double gap = 5}) {
  for (final m in path.computeMetrics()) {
    var d = 0.0;
    while (d < m.length) {
      canvas.drawPath(m.extractPath(d, math.min(d + dash, m.length)), paint);
      d += dash + gap;
    }
  }
}

Path _smooth(List<Offset> p) {
  final path = Path()..moveTo(p.first.dx, p.first.dy);
  for (var i = 0; i < p.length - 1; i++) {
    final a = p[i];
    final b = p[i + 1];
    final cx = (a.dx + b.dx) / 2;
    path.cubicTo(cx, a.dy, cx, b.dy, b.dx, b.dy);
  }
  return path;
}

// ------------------------------------------------------------ Sales Growth

/// Area + line chart. The line draws itself from left to right.
class GrowthChart extends StatelessWidget {
  const GrowthChart({
    super.key,
    required this.labels,
    required this.sales,
    required this.target,
    this.height = 190,
  });

  final List<String> labels;
  final List<double> sales;
  final List<double> target;
  final double height;

  @override
  Widget build(BuildContext context) {
    final sig = '${sales.join(",")}|${target.join(",")}';

    // Theme colors
    final teal = AppThemes.current.tealHighlight;
    final gold = AppThemes.current.goldLight;
    // Grid ko thora dark kiya taake light mode mein saaf nazar aaye
    final gridColor = AppThemes.current.isDark
        ? AppThemes.current.borderColor
        : AppThemes.current.borderColor.withValues(alpha: 0.8);
    final textColor = AppThemes.current.textMuted;

    return TweenAnimationBuilder<double>(
      key: ValueKey(sig),
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 1400),
      curve: Curves.easeInOutCubic,
      builder: (context, t, child) => SizedBox(
        height: height,
        width: double.infinity,
        child: CustomPaint(
          painter: _GrowthPainter(
            labels: labels,
            sales: sales,
            target: target,
            progress: t,
            line: teal,
            pace: gold,
            grid: gridColor,
            text: textColor,
          ),
        ),
      ),
    );
  }
}

class _GrowthPainter extends CustomPainter {
  _GrowthPainter({
    required this.labels,
    required this.sales,
    required this.target,
    required this.progress,
    required this.line,
    required this.pace,
    required this.grid,
    required this.text,
  });

  final List<String> labels;
  final List<double> sales;
  final List<double> target;
  final double progress;
  final Color line;
  final Color pace;
  final Color grid;
  final Color text;

  @override
  void paint(Canvas canvas, Size size) {
    if (sales.isEmpty) return;
    const left = 26.0, right = 26.0, top = 12.0, bottom = 26.0;
    final w = size.width - left - right;
    final h = size.height - top - bottom;
    final n = sales.length;

    var maxV = 1.0;
    for (final v in [...sales, ...target]) {
      if (v > maxV) maxV = v;
    }
    maxV *= 1.15;

    double xAt(int i) => n == 1 ? left + w / 2 : left + w * i / (n - 1);
    double yAt(double v) => top + h - (v / maxV) * h;

    final gp = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final y = top + h * i / 3;
      canvas.drawLine(Offset(8, y), Offset(size.width - 8, y), gp);
    }
    for (var i = 0; i < n && i < labels.length; i++) {
      final tp = _label(labels[i], text, 10.5);
      tp.paint(canvas, Offset(xAt(i) - tp.width / 2, size.height - 17));
    }

    final pts = [for (var i = 0; i < n; i++) Offset(xAt(i), yAt(sales[i]))];
    final path = _smooth(pts);
    final baseY = top + h;

    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, size.width * progress, size.height));

    // target pace (dashed gold)
    if (target.any((v) => v > 0)) {
      final tp = _smooth(
          [for (var i = 0; i < n; i++) Offset(xAt(i), yAt(target[i]))]);
      _dashed(
          canvas,
          tp,
          Paint()
            ..color = pace
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6);
    }

    // soft area under the line
    final area = Path.from(path)
      ..lineTo(pts.last.dx, baseY)
      ..lineTo(pts.first.dx, baseY)
      ..close();
    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [line.withValues(alpha: 0.36), line.withValues(alpha: 0.02)],
        ).createShader(Rect.fromLTWH(0, top, size.width, h)),
    );

    // drop shadow of the line (gives the 3D feel)
    canvas.save();
    canvas.translate(0, 5);
    canvas.drawPath(
      path,
      Paint()
        ..color = line.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.restore();

    canvas.drawPath(
      path,
      Paint()
        ..color = line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.8
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    for (final p in pts) {
      if (p.dx > size.width * progress) continue;
      // Dot ke border ko card ke background se match kiya
      canvas.drawCircle(p, 5.5, Paint()..color = AppThemes.current.glassBg);
      canvas.drawCircle(p, 3.6, Paint()..color = line);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _GrowthPainter old) =>
      old.progress != progress ||
          old.sales != sales ||
          old.target != target ||
          old.grid != grid ||
          old.text != text;
}

// ---------------------------------------------------------- Sales Activity

/// Bars with a little 3D depth (front, top and side faces).
class ActivityChart extends StatelessWidget {
  const ActivityChart({
    super.key,
    required this.labels,
    required this.values,
    this.height = 190,
  });

  final List<String> labels;
  final List<double> values;
  final double height;

  @override
  Widget build(BuildContext context) {
    // Theme colors
    final gridColor = AppThemes.current.isDark
        ? AppThemes.current.borderColor
        : AppThemes.current.borderColor.withValues(alpha: 0.8);
    final textColor = AppThemes.current.textMuted;
    final valueTextColor = AppThemes.current.textMain;

    return TweenAnimationBuilder<double>(
      key: ValueKey(values.join(',')),
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 1300),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => SizedBox(
        height: height,
        width: double.infinity,
        child: CustomPaint(
          painter: _ActivityPainter(
            labels: labels,
            values: values,
            progress: t,
            grid: gridColor,
            text: textColor,
            valueText: valueTextColor,
          ),
        ),
      ),
    );
  }
}

class _ActivityPainter extends CustomPainter {
  _ActivityPainter({
    required this.labels,
    required this.values,
    required this.progress,
    required this.grid,
    required this.text,
    required this.valueText,
  });

  final List<String> labels;
  final List<double> values;
  final double progress;
  final Color grid;
  final Color text;
  final Color valueText;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    const left = 10.0, right = 10.0, top = 20.0, bottom = 24.0;
    final w = size.width - left - right;
    final h = size.height - top - bottom;
    final n = values.length;
    final slot = w / n;
    final barW = math.min(slot * 0.42, 46.0);
    final dx = barW * 0.32;
    final dy = barW * 0.28;

    var maxV = 1.0;
    for (final v in values) {
      if (v > maxV) maxV = v;
    }
    maxV *= 1.1;

    final gp = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final y = top + h * i / 3;
      canvas.drawLine(Offset(8, y), Offset(size.width - 8, y), gp);
    }

    // Theme colors for bars
    final teal = AppThemes.current.tealHighlight;
    final tealDark = Color.lerp(teal, Colors.black, 0.3)!;
    final tealLight = Color.lerp(teal, Colors.white, 0.3)!;

    final baseY = top + h;
    for (var i = 0; i < n; i++) {
      final cx = left + slot * i + slot / 2;
      final lp = _label(labels[i], text, 10.5);
      lp.paint(canvas, Offset(cx - lp.width / 2, size.height - 17));

      final stagger = ((progress * 1.5) - i * 0.12).clamp(0.0, 1.0);
      final eased = Curves.easeOutBack.transform(stagger);
      final bh = (values[i] / maxV) * (h - dy) * eased;
      if (values[i] <= 0 || bh <= 0.5) continue;

      final x = cx - (barW + dx) / 2;
      final y = baseY - bh;

      // side face
      canvas.drawPath(
        Path()
          ..moveTo(x + barW, y)
          ..lineTo(x + barW + dx, y - dy)
          ..lineTo(x + barW + dx, baseY - dy)
          ..lineTo(x + barW, baseY)
          ..close(),
        Paint()..color = tealDark,
      );
      // top face
      canvas.drawPath(
        Path()
          ..moveTo(x, y)
          ..lineTo(x + dx, y - dy)
          ..lineTo(x + barW + dx, y - dy)
          ..lineTo(x + barW, y)
          ..close(),
        Paint()..color = tealLight,
      );
      // front face
      final front = RRect.fromRectAndCorners(
        Rect.fromLTWH(x, y, barW, bh),
        topLeft: const Radius.circular(2),
        topRight: const Radius.circular(2),
      );
      canvas.drawRRect(
        front,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [tealLight, teal, tealDark],
          ).createShader(front.outerRect),
      );

      if (eased > 0.9) {
        final vp = _label(values[i].round().toString(), valueText, 10.5,
            weight: FontWeight.w700);
        vp.paint(canvas, Offset(x + barW / 2 - vp.width / 2 + dx / 2, y - dy - 15));
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ActivityPainter old) =>
      old.progress != progress ||
          old.values != values ||
          old.grid != grid ||
          old.text != text;
}

// ---------------------------------------------------------- Monthly Target

/// Circular progress ring that sweeps in and counts the percentage.
class TargetRing extends StatelessWidget {
  const TargetRing({super.key, required this.percent, this.size = 150});

  /// 0 to 100 (values above 100 fill the ring).
  final double percent;
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = (percent / 100).clamp(0.0, 1.0);

    // Theme colors
    // Light mode mein track ko thora zyada visible kiya
    final trackColor = AppThemes.current.isDark
        ? AppThemes.current.glassBg
        : AppThemes.current.borderColor.withValues(alpha: 0.5);
    final textColor = AppThemes.current.textMain;
    final hintColor = AppThemes.current.textMuted;

    return TweenAnimationBuilder<double>(
      key: ValueKey(percent),
      tween: Tween<double>(begin: 0, end: p),
      duration: const Duration(milliseconds: 1400),
      curve: Curves.easeOutCubic,
      builder: (context, v, child) {
        return SizedBox(
          width: size,
          height: size,
          child: Stack(alignment: Alignment.center, children: [
            CustomPaint(
              size: Size(size, size),
              painter: _RingPainter(
                value: v,
                track: trackColor,
              ),
            ),
            Column(mainAxisSize: MainAxisSize.min, children: [
              Text('${(v * 100).round()}%',
                  style: TextStyle(
                      fontSize: size * 0.19,
                      fontWeight: FontWeight.w800,
                      color: textColor)),
              Text('ACHIEVED',
                  style: TextStyle(
                      fontSize: size * 0.065,
                      letterSpacing: 1,
                      color: hintColor)),
            ]),
          ]),
        );
      },
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.value, required this.track});
  final double value;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.085;
    final c = size.center(Offset.zero);
    final r = size.width / 2 - stroke;
    final rect = Rect.fromCircle(center: c, radius: r);

    canvas.drawCircle(
        c,
        r,
        Paint()
          ..color = track
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke);

    if (value <= 0) return;
    final sweep = 2 * math.pi * value;

    // Theme colors for ring
    final teal = AppThemes.current.tealHighlight;
    final tealDark = Color.lerp(teal, Colors.black, 0.3)!;
    final tealLight = Color.lerp(teal, Colors.white, 0.3)!;

    canvas.drawArc(
      rect,
      -math.pi / 2,
      sweep,
      false,
      Paint()
        ..color = teal.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );
    canvas.drawArc(
      rect,
      -math.pi / 2,
      sweep,
      false,
      Paint()
        ..shader = SweepGradient(
          startAngle: 0,
          endAngle: 2 * math.pi,
          colors: [tealDark, teal, tealLight],
          transform: const GradientRotation(-math.pi / 2),
        ).createShader(rect)
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.value != value || old.track != track;
}

// ------------------------------------------------------------------ Funnel

class FunnelBar extends StatelessWidget {
  const FunnelBar({
    super.key,
    required this.label,
    required this.value,
    required this.max,
    this.index = 0,
  });

  final String label;
  final int value;
  final int max;
  final int index;

  @override
  Widget build(BuildContext context) {
    final ratio = max <= 0 ? 0.0 : (value / max).clamp(0.0, 1.0);

    // Theme colors
    final trackColor = AppThemes.current.isDark
        ? AppThemes.current.glassBg
        : AppThemes.current.borderColor.withValues(alpha: 0.5);
    final textColor = AppThemes.current.textMuted;
    final valueColor = AppThemes.current.textMain;
    final teal = AppThemes.current.tealHighlight;
    final tealDark = Color.lerp(teal, Colors.black, 0.3)!;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(children: [
        SizedBox(
          width: 108,
          child: Text(label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, color: textColor)),
        ),
        Expanded(
          child: TweenAnimationBuilder<double>(
            key: ValueKey('$label-$value-$max'),
            tween: Tween<double>(begin: 0, end: ratio),
            duration: Duration(milliseconds: 700 + index * 120),
            curve: Curves.easeOutCubic,
            builder: (context, v, child) => Container(
              height: 12,
              decoration: BoxDecoration(
                color: trackColor,
                borderRadius: BorderRadius.circular(8),
              ),
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: v,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    gradient: LinearGradient(
                        colors: [tealDark, teal]),
                    boxShadow: [
                      BoxShadow(
                        color: teal.withValues(alpha: 0.45),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        SizedBox(
          width: 34,
          child: Text('$value',
              textAlign: TextAlign.right,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: valueColor)),
        ),
      ]),
    );
  }
}