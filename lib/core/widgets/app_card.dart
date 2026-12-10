import 'package:flutter/material.dart';
import '../../config/app_theme.dart';

class AppCard extends StatefulWidget {
  final Widget child;
  final EdgeInsets padding;
  final Color? accentColor;
  final bool enable3D;
  final VoidCallback? onTap;

  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.accentColor,
    this.enable3D = false,
    this.onTap,
  });

  @override
  State<AppCard> createState() => _AppCardState();
}

class _AppCardState extends State<AppCard> {
  double _rotateX = 0;
  double _rotateY = 0;
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = AppThemes.current;

    // Theme ke hisaab se Border aur Shadow adjust karein
    Color borderColor = theme.borderColor;
    List<BoxShadow> shadows = [];

    if (theme.isDark) {
      // Crimson Apex (Neon Glow)
      borderColor = _isHovered
          ? theme.tealHighlight.withValues(alpha: 0.5)
          : theme.tealHighlight.withValues(alpha: 0.15); // Halka neon border
      shadows = [
        BoxShadow(
          color: theme.tealHighlight.withValues(alpha: _isHovered ? 0.15 : 0.05),
          blurRadius: _isHovered ? 20 : 10,
          spreadRadius: 1,
        )
      ];
    } else {
      // Ivory Executive (Clean Light Shadow)
      borderColor = _isHovered && widget.onTap != null
          ? theme.tealHighlight.withValues(alpha: 0.3)
          : theme.borderColor;
      shadows = [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.03),
          blurRadius: 10,
          offset: const Offset(0, 4),
        )
      ];
    }

    Widget cardContent = AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        color: theme.glassBg,
        borderRadius: BorderRadius.circular(14), // Modern 14px radius
        border: Border.all(color: borderColor, width: 1),
        boxShadow: shadows,
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.accentColor != null)
              Container(width: 4, color: widget.accentColor),
            Expanded(
              child: Padding(
                padding: widget.padding,
                child: widget.child,
              ),
            ),
          ],
        ),
      ),
    );

    if (widget.enable3D) {
      cardContent = MouseRegion(
        onHover: (event) {
          final size = context.size;
          if (size == null) return;
          final x = event.localPosition.dx;
          final y = event.localPosition.dy;
          setState(() {
            _isHovered = true;
            _rotateX = ((y / size.height) - 0.5) * 0.08;
            _rotateY = ((x / size.width) - 0.5) * -0.08;
          });
        },
        onExit: (_) {
          setState(() {
            _isHovered = false;
            _rotateX = 0;
            _rotateY = 0;
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          curve: Curves.easeOut,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.001)
            ..rotateX(_rotateX)
            ..rotateY(_rotateY),
          child: cardContent,
        ),
      );
    } else {
      cardContent = MouseRegion(
        onEnter: (_) => setState(() => _isHovered = true),
        onExit: (_) => setState(() => _isHovered = false),
        child: cardContent,
      );
    }

    if (widget.onTap != null) {
      return InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(14),
        child: cardContent,
      );
    }

    return cardContent;
  }
}

class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final Color? leftBorderColor;
  final Color? color;

  const GlassCard({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
    this.leftBorderColor,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = AppThemes.current;
    return Container(
      decoration: BoxDecoration(
        color: color ?? theme.glassBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.borderColor),
        boxShadow: [
          BoxShadow(color: theme.tealHighlight.withValues(alpha: 0.05), blurRadius: 20, offset: const Offset(0, 5)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (leftBorderColor != null) Container(width: 4, color: leftBorderColor),
            Expanded(
              child: Padding(
                padding: padding,
                child: child,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
