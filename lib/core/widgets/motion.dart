import 'dart:async';

import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../helpers/format.dart';

/// Number that counts up from 0 (like the HTML "count-up").
class CountUpText extends StatelessWidget {
  const CountUpText({
    super.key,
    required this.value,
    this.prefix = '',
    this.suffix = '',
    this.style,
    this.duration = const Duration(milliseconds: 900),
  });

  final num value;
  final String prefix;
  final String suffix;
  final TextStyle? style;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      key: ValueKey(value),
      tween: Tween<double>(begin: 0, end: value.toDouble()),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, v, child) =>
          Text('$prefix${fmtNum(v)}$suffix', style: style),
    );
  }
}

/// Fades and slides its child up when it first appears.
class Reveal extends StatefulWidget {
  const Reveal({super.key, required this.child, this.delay = Duration.zero});

  final Widget child;
  final Duration delay;

  @override
  State<Reveal> createState() => _RevealState();
}

class _RevealState extends State<Reveal> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 560));
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (widget.delay == Duration.zero) {
      _c.forward();
    } else {
      _timer = Timer(widget.delay, () {
        if (mounted) _c.forward();
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) {
        final t = Curves.easeOutCubic.transform(_c.value);
        return Opacity(
          opacity: t,
          child: Transform.translate(offset: Offset(0, 22 * (1 - t)), child: child),
        );
      },
    );
  }
}

/// A card with a 3D hover: it lifts, tilts towards the mouse and its shadow
/// grows. On touch screens it only gives a small press effect.
class TiltCard extends StatefulWidget {
  const TiltCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
    this.radius = 17,
    this.maxTilt = 0.07,
    this.lift = 4,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;
  final double radius;
  final double maxTilt; // radians
  final double lift; // pixels

  @override
  State<TiltCard> createState() => _TiltCardState();
}

class _TiltCardState extends State<TiltCard> {
  bool _hover = false;
  bool _down = false;
  Offset _tilt = Offset.zero;

  void _onHover(PointerEvent e) {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    final s = box.size;
    if (s.width <= 0 || s.height <= 0) return;
    final dx = ((e.localPosition.dx / s.width) * 2 - 1).clamp(-1.0, 1.0);
    final dy = ((e.localPosition.dy / s.height) * 2 - 1).clamp(-1.0, 1.0);
    setState(() {
      _hover = true;
      _tilt = Offset(dx.toDouble(), dy.toDouble());
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final tappable = widget.onTap != null;

    return MouseRegion(
      cursor: tappable ? SystemMouseCursors.click : MouseCursor.defer,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() {
        _hover = false;
        _down = false;
        _tilt = Offset.zero;
      }),
      onHover: _onHover,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onTapDown: tappable ? (_) => setState(() => _down = true) : null,
        onTapUp: tappable ? (_) => setState(() => _down = false) : null,
        onTapCancel: tappable ? () => setState(() => _down = false) : null,
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(end: _hover ? 1.0 : 0.0),
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          builder: (context, t, child) {
            final m = Matrix4.identity()
              ..setEntry(3, 2, 0.0011)
              ..translate(0.0, -widget.lift * t, 0.0)
              ..rotateX(-_tilt.dy * widget.maxTilt * t)
              ..rotateY(_tilt.dx * widget.maxTilt * t)
              ..scale(_down ? 0.985 : 1.0);
            final shadow = dark
                ? Colors.black.withValues(alpha: 0.28 + 0.16 * t)
                : AppColors.forest.withValues(alpha: 0.07 + 0.09 * t);
            return Transform(
              alignment: Alignment.center,
              transform: m,
              child: Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(widget.radius),
                  border: Border.all(color: theme.dividerColor),
                  boxShadow: [
                    BoxShadow(
                      color: shadow,
                      blurRadius: 22 + 20 * t,
                      offset: Offset(0, 10 + 10 * t),
                    ),
                  ],
                ),
                child: Padding(padding: widget.padding, child: child),
              ),
            );
          },
          child: widget.child,
        ),
      ),
    );
  }
}
