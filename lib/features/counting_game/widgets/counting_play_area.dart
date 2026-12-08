import 'package:material_ui/material_ui.dart';

import '../providers/counting_game_provider.dart';
import '../../../shared/widgets/yarn_frame.dart';

/// The white, purple-bordered play area (matching Bubble Pop) showing the
/// round's dots, pictures or picture strip.
///
/// The dots sit in their own [RepaintBoundary]. Each dot has a blurred
/// shadow, and teen-number answer signs animate below, so without the
/// boundary every frame of those animations would redraw up to 19 blurred
/// dots too.
class CountingPlayArea extends StatelessWidget {
  const CountingPlayArea({
    super.key,
    required this.round,
    required this.roundNumber,
    required this.colours,
    this.topInset = 0,
  });

  final CountingRound round;

  /// Space kept clear along the top of the play area, inside its border,
  /// so nothing is laid out under the question panel overlapping it.
  final double topInset;

  /// Keys the dots, so each round lays out afresh.
  final int roundNumber;
  final DotColourPair colours;

  @override
  Widget build(BuildContext context) {
    return YarnFrame(
      color: Colors.white,
      clipChild: true,
      child: Padding(
        padding: EdgeInsets.only(top: topInset),
        child: RepaintBoundary(
          child: _DotPlayArea(
            key: ValueKey(roundNumber),
            round: round,
            colours: colours,
          ),
        ),
      ),
    );
  }
}

class _DotPlayArea extends StatelessWidget {
  final CountingRound round;
  final DotColourPair colours;

  const _DotPlayArea({super.key, required this.round, required this.colours});

  @override
  Widget build(BuildContext context) {
    // Objects with a row-of-10 picture (candles) show that one picture
    // cropped to the count, rather than scattered separate pictures.
    final object = round.objectA;
    final strip = object?.stripImage;
    if (strip != null && round.objectB == object) {
      return _StripPlayArea(
        image: strip,
        count: round.total,
        fraction: object!.stripFraction(round.total),
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;
        final double radius = round.total <= 5
            ? 26
            : round.total <= 10
            ? 20
            : 14;

        // Composite dice counts (6-10) size each sub-pattern to a true pixel
        // square using the play area's actual w/h, rather than reading
        // pre-computed normalised positions that would stretch to fit
        // whatever aspect ratio the container happens to have.
        final diceCompositeCount = round.diceCompositeCount;

        // Levels 10 & 11 split the two groups into their own side-by-side
        // panels — one group's dice pattern on the left, the other's on the
        // right — so each group always keeps its own recognisable shape
        // instead of pips being scattered within one merged pattern.
        final bool isTwoPanel = colours.usesNumberColours;
        final double panelGap = w * 0.06;
        final double panelLeftWidth = (w - panelGap) / 2;

        final List<Offset> pixelPositions = isTwoPanel
            ? _twoPanelPipPositions(
                colours: colours,
                round: round,
                w: w,
                h: h,
                gap: panelGap,
                leftWidth: panelLeftWidth,
              )
            : diceCompositeCount == 10
            ? sideBySideDicePipPixelPositions(w, h)
            : diceCompositeCount != null
            ? stackedDicePipPixelPositions(diceCompositeCount, w, h)
            : round.positions.map((p) => Offset(p.dx * w, p.dy * h)).toList();

        final dots = <Widget>[
          if (round.showDivider)
            Positioned(
              left: w * 0.06,
              right: w * 0.06,
              top: h * 0.5 - 1,
              child: Container(height: 2, color: Colors.black26),
            ),
          if (isTwoPanel)
            ..._twoPanelDividers(
              colours: colours,
              round: round,
              w: w,
              h: h,
              gap: panelGap,
              leftWidth: panelLeftWidth,
            ),
        ];
        for (int i = 0; i < round.total; i++) {
          final pos = pixelPositions[i];
          if (round.images.isNotEmpty) {
            // Picture levels: about twice the dot's size, so the
            // pictures (balloons, candles, hats...) read clearly — a little
            // smaller on the busiest rounds (11-19 items) so they don't
            // crowd each other.
            final size = radius * (round.total > 10 ? 3.0 : 3.9);
            dots.add(
              Positioned(
                left: pos.dx - size / 2,
                top: pos.dy - size / 2,
                width: size,
                height: size,
                child: Image.asset(round.images[i], fit: BoxFit.contain),
              ),
            );
            continue;
          }
          final color = colours.isSplitFives(round)
              ? (i < round.countA ? splitFivesColourA : splitFivesColourB)
              : colours.usesNumberColours
              ? numberColours[i < round.countA ? round.countA : round.countB]!
              : (i < round.countA ? colours.colorA! : colours.colorB!);

          dots.add(
            Positioned(
              left: pos.dx - radius,
              top: pos.dy - radius,
              child: Container(
                width: radius * 2,
                height: radius * 2,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  // White (Cuisenaire "1") needs an outline to stay visible
                  // against the light play-area background; light yellow
                  // (5 + 5 rounds) gets a dark yellow one for the same reason.
                  border: color == Colors.white
                      ? Border.all(color: Colors.black26, width: 2)
                      : color == splitFivesColourA
                      ? Border.all(color: splitFivesColourB, width: 2)
                      : null,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.25),
                      blurRadius: 6,
                      offset: const Offset(2, 3),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        return Stack(children: dots);
      },
    );
  }
}

/// Shows the left [fraction] of [image] — a picture of 10 items in a row —
/// so exactly [count] items are visible, sitting on the play area's bottom
/// edge, centred across it, with no padding. From 5 items up the full
/// picture is scaled to the play area's width, so each item stays the same
/// size; below 5 the cropped part is scaled up to fill the play area.
class _StripPlayArea extends StatelessWidget {
  final String image;
  final int count;
  final double fraction;

  const _StripPlayArea({
    required this.image,
    required this.count,
    required this.fraction,
  });

  /// [child] cropped to its left [fraction]: the Align reports only that
  /// width, and the ClipRect hides the rest.
  Widget _cropped(Widget child) => ClipRect(
    child: Align(
      alignment: Alignment.centerLeft,
      widthFactor: fraction,
      child: child,
    ),
  );

  @override
  Widget build(BuildContext context) {
    if (count < 5) {
      return SizedBox.expand(
        child: FittedBox(
          alignment: Alignment.bottomCenter,
          child: _cropped(Image.asset(image)),
        ),
      );
    }
    // Measure the play area so the full 10-item picture is exactly its
    // width.
    return LayoutBuilder(
      builder: (context, constraints) => SizedBox.expand(
        child: Align(
          alignment: Alignment.bottomCenter,
          child: _cropped(
            Image.asset(
              image,
              width: constraints.maxWidth,
              fit: BoxFit.fitWidth,
            ),
          ),
        ),
      ),
    );
  }
}

/// Pixel-space positions for levels 5 & 6's two-panel layout: colour A's
/// group on the left, colour B's on the right, each confined to its own
/// half so neither is stretched by the other's shape.
///
/// Both panels use the usual dice-face pattern for their count. Level 11's
/// left panel is always the fixed 10-block (two rows of 5); its right panel
/// falls back to that same stacked 10-block — rather than the dice
/// pattern's usual side-by-side fives — whenever it reaches 10, so both
/// panels show "10" identically.
List<Offset> _twoPanelPipPositions({
  required DotColourPair colours,
  required CountingRound round,
  required double w,
  required double h,
  required double gap,
  required double leftWidth,
}) {
  final double rightWidth = w - gap - leftWidth;
  final Offset rightOffset = Offset(leftWidth + gap, 0);

  final List<Offset> leftPositions = colours.isTeenGrid
      ? tenBlockStackedPipPositions(leftWidth, h)
      : dicePatternPipPixelPositions(round.countA, leftWidth, h);

  final List<Offset> rightPositions = colours.isTeenGrid && round.countB == 10
      ? tenBlockStackedPipPositions(rightWidth, h)
      : dicePatternPipPixelPositions(round.countB, rightWidth, h);

  return [...leftPositions, ...rightPositions.map((p) => p + rightOffset)];
}

/// Divider lines for the two-panel layout: level 6's left panel always
/// shows one (it's always the stacked 5-over-5 "10" block), and either
/// panel also shows one whenever its own count (6, 8, 9, or a right-panel 10
/// on level 6) uses a stacked pattern.
List<Widget> _twoPanelDividers({
  required DotColourPair colours,
  required CountingRound round,
  required double w,
  required double h,
  required double gap,
  required double leftWidth,
}) {
  final double rightWidth = w - gap - leftWidth;
  final bool leftShowsDivider =
      colours.isTeenGrid ||
      round.countA == 6 ||
      round.countA == 8 ||
      round.countA == 9;
  final bool rightShowsDivider =
      round.countB == 6 ||
      round.countB == 8 ||
      round.countB == 9 ||
      (colours.isTeenGrid && round.countB == 10);

  return [
    if (leftShowsDivider)
      Positioned(
        left: leftWidth * 0.06,
        right: w - leftWidth + leftWidth * 0.06,
        top: h * 0.5 - 1,
        child: Container(height: 2, color: Colors.black26),
      ),
    if (rightShowsDivider)
      Positioned(
        left: leftWidth + gap + rightWidth * 0.06,
        right: rightWidth * 0.06,
        top: h * 0.5 - 1,
        child: Container(height: 2, color: Colors.black26),
      ),
  ];
}
