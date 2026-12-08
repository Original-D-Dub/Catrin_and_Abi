import 'dart:math';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../shared/widgets/paper_texture_overlay.dart';
import '../../../shared/widgets/torn_paper_panel.dart';
import '../../counting_game/providers/counting_game_provider.dart'
    show dicePatternPipPixelPositions;

/// The question across the top of a torn paper panel, with the dot pattern
/// in a row beneath it (in landscape, the question on the left and the dots
/// on the right). The box is a fixed size whatever the count, so
/// nothing jumps between rounds.
///
/// The counting game's near-equal "five" patterns, laid out in a row: a die
/// face for 1-5, and two die faces side by side split by a dividing line for
/// 6-10 (3 and 3, 3 and 4, 4 and 4, 4 and 5, 5 and 5).
///
/// Sits in its own [RepaintBoundary]: the paper texture and the clipped
/// multiply layer over the dots are costly to paint, and this keeps the
/// race track's animations (racers sliding and walking) from repainting it.
class RaceQuestionBox extends StatelessWidget {
  final String question;

  /// Dots to show (1-10); anything else shows an empty row.
  final int count;

  /// Picks this box's patch of paper texture, so each question shows a
  /// different one.
  final int textureIndex;

  /// Multiplies the question's font size (1.5 on tablets in landscape).
  final double questionFontScale;

  const RaceQuestionBox({
    super.key,
    required this.question,
    required this.count,
    this.textureIndex = 0,
    this.questionFontScale = 1.0,
  });

  /// Golden-ratio steps across the texture image, so consecutive
  /// [textureIndex] values land on well-separated patches.
  static Offset _textureOffset(int index) {
    const phi = 0.6180339887;
    const phi2 = 0.7548776662;
    return Offset((0.31 + index * phi) % 1.0, (0.57 + index * phi2) % 1.0);
  }

  /// Side of each square die face. The pattern helpers put neighbouring
  /// pips about 0.28 of a face apart.
  static const double _cell = 120.0;

  /// Space between the two die faces of a 6-10 pattern, with the dividing
  /// line down its middle.
  static const double _gap = _cell * 0.3;

  static const double _dotSize = 28.0;

  /// Paper texture opacity for this box, on the paper and over the dots.
  static const double _textureOpacity = 0.4;

  /// The two die faces side by side that make up counts 6-10.
  static const Map<int, List<int>> _splits = {
    6: [3, 3],
    7: [3, 4],
    8: [4, 4],
    9: [4, 5],
    10: [5, 5],
  };

  @override
  Widget build(BuildContext context) {
    // In landscape the question sits on the left and the dots on the
    // right, so the box takes less height; in portrait they stack.
    final landscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    final questionText = Text(
      question,
      textAlign: TextAlign.center,
      style: TextStyle(
        fontFamily: 'Quicksand',
        fontSize: AppSizes.fontSizeLarge * questionFontScale,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
      ),
    );
    final dots = SizedBox(
      height: _cell,
      child: LayoutBuilder(
        builder: (context, constraints) => _buildDots(constraints.maxWidth),
      ),
    );
    // Textured white paper with torn left and right edges, matching the
    // counting game's question box.
    return RepaintBoundary(
      child: TornPaperPanel(
        texture: PaperTextureOverlay(
          textureOffset: _textureOffset(textureIndex),
          blendMode: BlendMode.srcATop,
          opacity: _textureOpacity,
        ),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSizes.spacingSmall),
          child: landscape
              ? Row(
                  children: [
                    Expanded(child: questionText),
                    const SizedBox(width: AppSizes.spacingSmall),
                    Expanded(child: dots),
                  ],
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    questionText,
                    const SizedBox(height: AppSizes.spacingSmall),
                    dots,
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildDots(double width) {
    if (count < 1 || count > 10) return const SizedBox.shrink();

    final faces = _splits[count] ?? [count];
    // Narrow screens shrink the faces to fit the row.
    final cell = min(_cell, (width - _gap * (faces.length - 1)) / faces.length);
    final rowWidth = cell * faces.length + _gap * (faces.length - 1);
    final rowLeft = (width - rowWidth) / 2;
    final top = (_cell - cell) / 2;

    final positions = <Offset>[
      for (var i = 0; i < faces.length; i++)
        for (final pip in dicePatternPipPixelPositions(faces[i], cell, cell))
          pip + Offset(rowLeft + i * (cell + _gap), top),
    ];

    final divider = faces.length == 2
        ? Rect.fromLTWH(rowLeft + cell + _gap / 2 - 1, top, 2, _cell - 2 * top)
        : null;

    return Stack(
      children: [
        if (divider != null)
          Positioned.fromRect(
            rect: divider,
            child: const ColoredBox(color: Colors.black26),
          ),
        for (final pos in positions)
          Positioned(
            left: pos.dx - _dotSize / 2,
            top: pos.dy - _dotSize / 2,
            child: const SizedBox(
              width: _dotSize,
              height: _dotSize,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.abiPink,
                ),
              ),
            ),
          ),
        // Paper texture multiplied over the dots (and divider), clipped to
        // them, so they look painted onto the paper rather than stuck on.
        Positioned.fill(
          child: ClipPath(
            clipper: _DotsClipper(positions, _dotSize / 2, divider),
            child: PaperTextureOverlay(
              textureOffset: _textureOffset(textureIndex),
              blendMode: BlendMode.multiply,
              opacity: _textureOpacity,
            ),
          ),
        ),
      ],
    );
  }
}

/// Clips to the question box's dots (circles of [radius] at [centres]) and
/// the optional [divider] between two die faces.
class _DotsClipper extends CustomClipper<Path> {
  const _DotsClipper(this.centres, this.radius, this.divider);

  final List<Offset> centres;
  final double radius;
  final Rect? divider;

  @override
  Path getClip(Size size) {
    final path = Path();
    for (final c in centres) {
      path.addOval(Rect.fromCircle(center: c, radius: radius));
    }
    if (divider != null) path.addRect(divider!);
    return path;
  }

  @override
  bool shouldReclip(_DotsClipper old) =>
      old.radius != radius ||
      old.divider != divider ||
      !listEquals(old.centres, centres);
}
