import 'dart:math' show pi, sin;

import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';

/// The number line: ticks and numbers, the cakes already on it, new cakes
/// popping on as the answer is counted on, cakes past the end tumbling off
/// into a pile, and (on counting levels) each cake hopping as it's counted.
///
/// Sits in its own [RepaintBoundary], so the hops, pop-ins and drops
/// repaint only the line — not the header picture, the answer buttons or
/// the tiled background.
class NumberLineTrack extends StatelessWidget {
  final int originalCount;
  final int filledCount;

  /// Counting levels: how many positions have been counted so far. Each
  /// counted cake gives a little hop and each counted number turns
  /// [_countedColour] — including numbers past the last cake, so an
  /// over-count shows where it went too far.
  final int countedCount;
  final int divisions;
  final String roundKey;

  const NumberLineTrack({
    super.key,
    required this.originalCount,
    required this.filledCount,
    required this.roundKey,
    this.countedCount = 0,
    this.divisions = 10,
  });

  static const Color _countedColour = AppColors.abiPink;

  // Per-pile-slot: x-drift, extra-y, rotation angle (radians).
  // Index 0 = first cake to fall, index 1 = second, etc.
  static const _pileX = <double>[0.0, -14.0, 12.0, -7.0, 9.0];
  static const _pileY = <double>[0.0, 3.0, 1.0, 5.0, 2.0];
  static const _pileAngle = <double>[
    pi,
    pi * 0.8,
    pi * 1.15,
    pi * 0.9,
    pi * 1.1,
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final cellWidth = w / divisions;

        // Scale cakes to fit the cell width — larger on level 1 (6 cells),
        // smaller on levels 2/3 (11 cells) so they don't overlap.
        final circleRadius = (cellWidth * 0.46).clamp(12.0, 16.0);
        const double lineY = 56.0;
        const double tickExtendAbove = 6.0;
        const double tickExtendBelow = 8.0;
        const double numberY = lineY + tickExtendBelow + 4.0;
        const double totalHeight = numberY + 24.0;
        const double dropDistance = 80.0;

        final totalOnLine = originalCount + filledCount;
        final widgets = <Widget>[];

        // Horizontal line — one cell shorter to leave a drop-off zone at the end.
        widgets.add(
          Positioned(
            left: cellWidth * 0.5,
            width: cellWidth * (divisions - 2).toDouble(),
            top: lineY,
            child: Container(height: 3, color: Colors.black87),
          ),
        );

        // Tick marks and number labels for on-line positions only.
        for (int i = 0; i < divisions - 1; i++) {
          final cx = cellWidth * (i + 0.5);
          widgets.add(
            Positioned(
              left: cx - 1.5,
              top: lineY - tickExtendAbove,
              child: Container(
                width: 3,
                height: tickExtendAbove + tickExtendBelow,
                color: Colors.black87,
              ),
            ),
          );
          widgets.add(
            Positioned(
              left: cx - cellWidth * 0.45,
              top: numberY,
              width: cellWidth * 0.9,
              child: Text(
                '${i + 1}',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Quicksand',
                  fontSize: 15,
                  fontWeight: i < countedCount
                      ? FontWeight.w800
                      : FontWeight.w600,
                  color: i < countedCount ? _countedColour : Colors.black87,
                ),
              ),
            ),
          );
        }

        // Cakes — extend beyond divisions to show all overflow cakes.
        final cakeTop = lineY - tickExtendAbove - circleRadius * 2 - 4;
        // All off-line cakes share the same starting x (the tip of the line).
        final offLineCx = cellWidth * (divisions - 0.5);

        for (int i = 0; i < totalOnLine; i++) {
          final isOriginal = i < originalCount;
          final isOffLine = i >= divisions - 1;

          final imageWidget = SizedBox(
            width: circleRadius * 2,
            height: circleRadius * 2,
            child: Image.asset(
              isOriginal
                  ? 'assets/images/make10_number_line/cacen-melyn.png'
                  : 'assets/images/make10_number_line/cacen-pinc.png',
              fit: BoxFit.contain,
            ),
          );

          if (isOffLine) {
            final offIdx = (i - (divisions - 1)).clamp(0, _pileX.length - 1);
            final dx = _pileX[offIdx];
            final dy = _pileY[offIdx];
            final angle = _pileAngle[offIdx];

            widgets.add(
              Positioned(
                left: offLineCx - circleRadius,
                top: cakeTop,
                child: TweenAnimationBuilder<double>(
                  key: ValueKey('offLine_${roundKey}_$i'),
                  tween: Tween(begin: 0.0, end: 1.0),
                  duration: const Duration(milliseconds: 1200),
                  builder: (_, t, _) {
                    final scale = Curves.easeOutBack.transform(
                      (t / 0.25).clamp(0.0, 1.0),
                    );
                    final dropProgress = Curves.easeIn.transform(
                      ((t - 0.35) / 0.65).clamp(0.0, 1.0),
                    );
                    return Transform.translate(
                      offset: Offset(
                        dx * dropProgress,
                        dropProgress * (dropDistance + dy),
                      ),
                      child: Transform.rotate(
                        angle: dropProgress * angle,
                        child: Transform.scale(
                          scale: scale,
                          child: imageWidget,
                        ),
                      ),
                    );
                  },
                ),
              ),
            );
          } else {
            final cx = cellWidth * (i + 0.5);
            widgets.add(
              Positioned(
                left: cx - circleRadius,
                top: cakeTop,
                child: isOriginal && i < countedCount
                    // Counted: a quick hop, keyed so it plays once per count.
                    ? TweenAnimationBuilder<double>(
                        key: ValueKey('counted_${roundKey}_$i'),
                        tween: Tween(begin: 0.0, end: 1.0),
                        duration: const Duration(milliseconds: 400),
                        builder: (_, t, child) => Transform.translate(
                          offset: Offset(0, -10 * sin(t * pi)),
                          child: child,
                        ),
                        child: imageWidget,
                      )
                    : isOriginal
                    ? imageWidget
                    : TweenAnimationBuilder<double>(
                        key: ValueKey('filled_${roundKey}_$i'),
                        tween: Tween(begin: 0.0, end: 1.0),
                        duration: const Duration(milliseconds: 280),
                        curve: Curves.easeOutBack,
                        builder: (_, v, child) =>
                            Transform.scale(scale: v, child: child),
                        child: imageWidget,
                      ),
              ),
            );
          }
        }

        // Clip.none lets falling cakes overflow below the widget's bounds.
        return RepaintBoundary(
          child: ClipRect(
            clipBehavior: Clip.none,
            child: SizedBox(
              height: totalHeight,
              child: Stack(children: widgets),
            ),
          ),
        );
      },
    );
  }
}
