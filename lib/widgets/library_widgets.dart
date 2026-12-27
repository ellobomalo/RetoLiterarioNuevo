import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Full-bleed atmospheric backdrop inspired by a cozy grand home library:
/// dark mahogany bookshelves, arched sunlit window, cognac leather, warm brass
/// sconces, and a navy/terracotta Persian rug. Includes a tuned espresso scrim
/// so foreground typography always exceeds WCAG 2.1 AA contrast.
class LibraryBackdrop extends StatelessWidget {
  const LibraryBackdrop({
    super.key,
    required this.child,
    this.scrimStrength = 0.72,
    this.showTopSconceGlow = true,
  });

  final Widget child;

  /// Overall opacity weight of the mahogany gradient overlay (`0.0`–`1.0`).
  final double scrimStrength;
  final bool showTopSconceGlow;

  @override
  Widget build(BuildContext context) {
    final topAlpha = (scrimStrength * 0.68).clamp(0.0, 0.92);
    final midAlpha = (scrimStrength * 0.88).clamp(0.0, 0.95);
    final botAlpha = (scrimStrength * 0.96).clamp(0.0, 0.98);

    return Stack(
      fit: StackFit.expand,
      children: [
        ExcludeSemantics(
          child: Image.asset(
            'assets/img/biblioteca_fondo.jpg',
            fit: BoxFit.cover,
            alignment: const Alignment(-0.1, 0.0),
            errorBuilder: (_, _, _) => const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF2C1E14),
                    LibraryColors.mahoganyDark,
                    LibraryColors.espressoDeep,
                  ],
                ),
              ),
            ),
          ),
        ),
        // Warm espresso gradient scrim for readable editorial typography.
        IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0.0, 0.42, 1.0],
                colors: [
                  LibraryColors.espressoDeep.withValues(alpha: topAlpha),
                  LibraryColors.mahoganyDark.withValues(alpha: midAlpha),
                  LibraryColors.espressoDeep.withValues(alpha: botAlpha),
                ],
              ),
            ),
          ),
        ),
        if (showTopSconceGlow)
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0.0, -0.58),
                  radius: 0.95,
                  colors: [
                    LibraryColors.sconceGlow.withValues(alpha: 0.14),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
        child,
      ],
    );
  }
}

/// Ornamental antique-brass horizontal divider evoking classic embossed
/// leather book bindings.
class GildedRule extends StatelessWidget {
  const GildedRule({
    super.key,
    this.width = 160,
    this.color = LibraryColors.brassGold,
  });

  final double width;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: 14,
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 1,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    color.withValues(alpha: 0.0),
                    color.withValues(alpha: 0.85),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Transform.rotate(
              angle: 0.785398, // 45 degrees
              child: Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(1),
                ),
              ),
            ),
          ),
          Expanded(
            child: Container(
              height: 1,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    color.withValues(alpha: 0.85),
                    color.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Arched frame echoing the grand arched window of the library photograph.
class ArchedEmblemFrame extends StatelessWidget {
  const ArchedEmblemFrame({
    super.key,
    required this.child,
    this.width = 88,
    this.height = 104,
  });

  final Widget child;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: LibraryColors.walnutSurface.withValues(alpha: 0.82),
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(width / 2),
          bottom: const Radius.circular(14),
        ),
        border: Border.all(
          color: LibraryColors.brassGold.withValues(alpha: 0.55),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: LibraryColors.sconceGlow.withValues(alpha: 0.16),
            blurRadius: 24,
            spreadRadius: 1,
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.45),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Subtle inner arch line recalling window mullions.
          Positioned.fill(
            child: Container(
              margin: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular((width - 10) / 2),
                  bottom: const Radius.circular(10),
                ),
                border: Border.all(
                  color: LibraryColors.brassGold.withValues(alpha: 0.2),
                  width: 1,
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

/// Crisp vector-rendered miniature leather-bound Tomo (life token).
/// Scales sharply at any DPI and replaces the blurry cutout image asset.
class TomoIcon extends StatelessWidget {
  const TomoIcon({
    super.key,
    required this.active,
    this.isWarning = false,
    this.width = 24,
    this.height = 30,
  });

  final bool active;
  final bool isWarning;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final coverColor = isWarning
        ? LibraryColors.terracotta
        : active
            ? LibraryColors.cognacLeather
            : LibraryColors.woodBorder.withValues(alpha: 0.45);
    final bandColor = active
        ? LibraryColors.brassGold
        : LibraryColors.parchmentSoft.withValues(alpha: 0.28);

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 260),
      opacity: active ? 1.0 : 0.30,
      child: SizedBox(
        width: width,
        height: height,
        child: CustomPaint(
          painter: _TomoPainter(
            coverColor: coverColor,
            spineColor: isWarning
                ? const Color(0xFF7D2E18)
                : LibraryColors.saddleBrown,
            bandColor: bandColor,
            pageColor: LibraryColors.parchment,
            ribbonColor: isWarning
                ? LibraryColors.sconceGlow
                : LibraryColors.terracotta,
            active: active,
          ),
        ),
      ),
    );
  }
}

class _TomoPainter extends CustomPainter {
  const _TomoPainter({
    required this.coverColor,
    required this.spineColor,
    required this.bandColor,
    required this.pageColor,
    required this.ribbonColor,
    required this.active,
  });

  final Color coverColor;
  final Color spineColor;
  final Color bandColor;
  final Color pageColor;
  final Color ribbonColor;
  final bool active;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final bodyRect = RRect.fromRectAndCorners(
      Rect.fromLTWH(0, 0, w, h - 2),
      topLeft: const Radius.circular(3.5),
      bottomLeft: const Radius.circular(3.5),
      topRight: const Radius.circular(2.5),
      bottomRight: const Radius.circular(2.5),
    );

    // Shadow
    if (active) {
      canvas.drawRRect(
        bodyRect.shift(const Offset(0, 1.5)),
        Paint()..color = Colors.black.withValues(alpha: 0.35),
      );
    }

    // Main leather cover
    canvas.drawRRect(bodyRect, Paint()..color = coverColor);

    // Spine strip on the left
    final spineWidth = w * 0.28;
    final spineRect = RRect.fromRectAndCorners(
      Rect.fromLTWH(0, 0, spineWidth, h - 2),
      topLeft: const Radius.circular(3.5),
      bottomLeft: const Radius.circular(3.5),
    );
    canvas.drawRRect(spineRect, Paint()..color = spineColor);

    // Embossed gold spine ridges
    final bandPaint = Paint()
      ..color = bandColor
      ..strokeWidth = 1.3;
    for (final ratio in const [0.22, 0.45, 0.68]) {
      final y = (h - 2) * ratio;
      canvas.drawLine(Offset(1, y), Offset(spineWidth - 1, y), bandPaint);
    }

    // Cream page edge strip at bottom
    final pageRect = Rect.fromLTWH(spineWidth * 0.85, h - 5.5, w - spineWidth * 0.9, 3.0);
    canvas.drawRRect(
      RRect.fromRectAndRadius(pageRect, const Radius.circular(1)),
      Paint()..color = pageColor.withValues(alpha: active ? 0.92 : 0.45),
    );

    // Small gold frame emblem on front cover
    final emblemRect = Rect.fromLTWH(
      spineWidth + (w - spineWidth) * 0.22,
      h * 0.22,
      (w - spineWidth) * 0.56,
      h * 0.42,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(emblemRect, const Radius.circular(1.5)),
      Paint()
        ..color = bandColor.withValues(alpha: 0.72)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9,
    );

    // Bookmark ribbon peeking out the bottom
    if (active) {
      final rx = w * 0.60;
      final path = Path()
        ..moveTo(rx, h - 3.5)
        ..lineTo(rx + 4.2, h - 3.5)
        ..lineTo(rx + 4.2, h + 1.5)
        ..lineTo(rx + 2.1, h - 0.5)
        ..lineTo(rx, h + 1.5)
        ..close();
      canvas.drawPath(path, Paint()..color = ribbonColor);
    }
  }

  @override
  bool shouldRepaint(covariant _TomoPainter oldDelegate) {
    return oldDelegate.coverColor != coverColor ||
        oldDelegate.bandColor != bandColor ||
        oldDelegate.active != active;
  }
}

/// Consistent translucent dark-walnut container matching the library atmosphere.
class LibraryPanel extends StatelessWidget {
  const LibraryPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.borderColor,
    this.backgroundColor,
    this.borderRadius = LibraryMetrics.cardRadius,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? borderColor;
  final Color? backgroundColor;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color:
            backgroundColor ?? LibraryColors.walnutSurface.withValues(alpha: 0.86),
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: borderColor ?? LibraryColors.brassGold.withValues(alpha: 0.25),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }
}
