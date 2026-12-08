import 'dart:math';
import 'dart:ui' as ui show Image;
import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import 'texture_cache.dart';

/// A white paper panel with torn paper edges on its left and right sides.
///
/// [child] sits on a plain white background between the two edges. Each
/// edge shows a randomly chosen slice of a tall torn-edge image, so the
/// paper looks a little different every time the panel is built fresh
/// (give it a new key to get a new tear).
///
/// An optional [texture] is painted over the paper — torn edges included,
/// clipped to the paper's own shape — and beneath [child].
class TornPaperPanel extends StatefulWidget {
  /// Content shown on the white paper between the torn edges.
  final Widget child;

  /// Painted over the whole sheet of paper but not past it: only where the
  /// paper is, and fading out with the torn edges' soft alpha. It should
  /// paint with [BlendMode.srcATop] — e.g.
  /// `PaperTextureOverlay(blendMode: BlendMode.srcATop)` — so it tints the
  /// paper without spilling onto the background behind the tears.
  final Widget? texture;

  /// Opacity of the whole sheet of paper (edges, texture and [tint]), not
  /// of [child]. Applied to the sheet as one layer, so the torn edges and
  /// the paper between them never overlap into darker seams.
  final double opacity;

  /// Colour washed over the paper, on top of [texture] and clipped to the
  /// paper's shape like it (e.g. a selection highlight). Null = none.
  final Color? tint;

  /// Where the left / right torn edge's slice is taken from along the tall
  /// edge image (-1 top to 1 bottom). Null = a random slice. Give
  /// neighbouring panels different values so their tears don't match.
  final double? leftEdgeY;
  final double? rightEdgeY;

  /// Drop shadow cast by the paper, following its torn outline (its
  /// spreadRadius is ignored). Null = no shadow.
  final BoxShadow? shadow;

  /// Shadow cast inwards from the paper's torn outline, over the texture
  /// (its spreadRadius is ignored). Null = none.
  final BoxShadow? innerShadow;

  const TornPaperPanel({
    super.key,
    required this.child,
    this.texture,
    this.opacity = 1.0,
    this.tint,
    this.leftEdgeY,
    this.rightEdgeY,
    this.shadow,
    this.innerShadow,
  });

  /// Room the torn edges take either side of [child] (left + right), at
  /// the current screen size: what's left of the panel's width is [child]'s.
  static double horizontalPaddingFor(BuildContext context) {
    final edgeScale = _TornPaperPanelState._edgeScaleFor(context);
    return (_TornPaperPanelState._leftEdgeWidth +
                _TornPaperPanelState._rightEdgeWidth) *
            edgeScale -
        2 * _TornPaperPanelState._edgeOverlap;
  }

  @override
  State<TornPaperPanel> createState() => _TornPaperPanelState();
}

class _TornPaperPanelState extends State<TornPaperPanel> {
  static const _leftAsset = 'assets/backgrounds/paper-edge-left.png';
  static const _rightAsset = 'assets/backgrounds/paper-edge-right.png';

  /// Narrow screens get the edges at 30% of their native width.
  static double _edgeScaleFor(BuildContext context) =>
      MediaQuery.sizeOf(context).width < 600 ? 0.3 : 1.0;

  /// Native widths of the torn paper edge images.
  static const double _leftEdgeWidth = 93;
  static const double _rightEdgeWidth = 75;

  /// How far the white paper runs under each torn edge, so no hairline of
  /// background shows at the seam (the edges' inner columns are
  /// anti-aliased, and the right one's isn't fully opaque). Both images are
  /// solid white for well over this far in, even at the narrow-screen scale.
  static const double _edgeOverlap = 4;

  /// Where each torn edge's slice is taken from along the image (-1 top to
  /// 1 bottom).
  late final double _leftEdgeY;
  late final double _rightEdgeY;

  @override
  void initState() {
    super.initState();
    final random = Random();
    _leftEdgeY = widget.leftEdgeY ?? random.nextDouble() * 2 - 1;
    _rightEdgeY = widget.rightEdgeY ?? random.nextDouble() * 2 - 1;
  }

  /// One torn paper edge, clipped to the panel's height and showing the
  /// slice of the tall image at [alignmentY].
  Widget _paperEdge(String asset, double width, double alignmentY) => ClipRect(
    child: OverflowBox(
      minWidth: width,
      maxWidth: width,
      minHeight: 0,
      maxHeight: double.infinity,
      alignment: Alignment(0, alignmentY),
      child: Image.asset(asset, width: width, fit: BoxFit.fitWidth),
    ),
  );

  /// Identity colour matrix, with alpha scaled by [opacity].
  static ColorFilter _alphaFilter(double opacity) =>
      ColorFilter.matrix(<double>[
        1, 0, 0, 0, 0, //
        0, 1, 0, 0, 0, //
        0, 0, 1, 0, 0, //
        0, 0, 0, opacity, 0, //
      ]);

  @override
  Widget build(BuildContext context) {
    final edgeScale = _edgeScaleFor(context);
    final leftWidth = _leftEdgeWidth * edgeScale;
    final rightWidth = _rightEdgeWidth * edgeScale;
    final padding = EdgeInsets.only(
      left: leftWidth - _edgeOverlap,
      right: rightWidth - _edgeOverlap,
    );
    final texture = widget.texture;
    final tint = widget.tint;
    final shadow = widget.shadow;
    final innerShadow = widget.innerShadow;
    // The plain sheet: white paper between the two torn edges.
    final sheet = <Widget>[
      Padding(
        padding: padding,
        child: const ColoredBox(color: Colors.white),
      ),
      Positioned(
        left: 0,
        top: 0,
        bottom: 0,
        width: leftWidth,
        child: _paperEdge(_leftAsset, leftWidth, _leftEdgeY),
      ),
      Positioned(
        right: 0,
        top: 0,
        bottom: 0,
        width: rightWidth,
        child: _paperEdge(_rightAsset, rightWidth, _rightEdgeY),
      ),
    ];
    Widget paper = Stack(
      fit: StackFit.expand,
      children: [
        ...sheet,
        ?texture,
        if (innerShadow != null)
          Positioned.fill(
            child: TextureBuilder(
              asset: _leftAsset,
              builder: (context, leftImage) => TextureBuilder(
                asset: _rightAsset,
                builder: (context, rightImage) {
                  if (leftImage == null || rightImage == null) {
                    return const SizedBox.shrink();
                  }
                  return IgnorePointer(
                    child: CustomPaint(
                      size: Size.infinite,
                      painter: _InnerShadowPainter(
                        shadow: innerShadow,
                        leftImage: leftImage,
                        rightImage: rightImage,
                        leftWidth: leftWidth,
                        rightWidth: rightWidth,
                        leftEdgeY: _leftEdgeY,
                        rightEdgeY: _rightEdgeY,
                        overlap: _edgeOverlap,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        if (tint != null)
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: tint,
                backgroundBlendMode: BlendMode.srcATop,
              ),
            ),
          ),
      ],
    );
    if (texture != null ||
        tint != null ||
        innerShadow != null ||
        widget.opacity < 1) {
      // A colour filter gives the paper a layer of its own, so the
      // texture's and tint's srcATop blends only see the paper — not the
      // background showing through the tears — and the whole sheet fades
      // to [opacity] together.
      paper = ColorFiltered(
        colorFilter: _alphaFilter(widget.opacity),
        child: paper,
      );
    }
    return Stack(
      children: [
        if (shadow != null)
          // The sheet's silhouette filled with the shadow colour, blurred
          // and offset, so the shadow follows the torn edges.
          Positioned.fill(
            child: IgnorePointer(
              child: Transform.translate(
                offset: shadow.offset,
                child: ImageFiltered(
                  imageFilter: ImageFilter.blur(
                    sigmaX: shadow.blurSigma,
                    sigmaY: shadow.blurSigma,
                  ),
                  child: ColorFiltered(
                    colorFilter: ColorFilter.mode(
                      shadow.color,
                      BlendMode.srcIn,
                    ),
                    child: Stack(fit: StackFit.expand, children: sheet),
                  ),
                ),
              ),
            ),
          ),
        Positioned.fill(child: paper),
        // Sizes the panel, as before: the child plus the paper's margins.
        Padding(padding: padding, child: widget.child),
      ],
    );
  }
}

/// Paints an inner shadow inside the paper's torn outline: the area outside
/// the outline, offset and blurred, composited onto the paper with
/// [BlendMode.srcATop] so it only darkens the paper. Retraces the outline
/// [_TornPaperPanelState] builds from widgets (white middle plus the two
/// edge slices).
class _InnerShadowPainter extends CustomPainter {
  _InnerShadowPainter({
    required this.shadow,
    required this.leftImage,
    required this.rightImage,
    required this.leftWidth,
    required this.rightWidth,
    required this.leftEdgeY,
    required this.rightEdgeY,
    required this.overlap,
  });

  final BoxShadow shadow;
  final ui.Image leftImage;
  final ui.Image rightImage;
  final double leftWidth;
  final double rightWidth;
  final double leftEdgeY;
  final double rightEdgeY;
  final double overlap;

  /// Where an edge image scaled to [width] sits, matching the widget
  /// version's OverflowBox alignment.
  Rect _edgeRect(
    ui.Image image,
    double left,
    double width,
    double alignY,
    double height,
  ) {
    final imageHeight = image.height * width / image.width;
    final top = (height - imageHeight) * (alignY + 1) / 2;
    return Rect.fromLTWH(left, top, width, imageHeight);
  }

  void _paintOutline(Canvas canvas, Size size, Paint paint) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.drawRect(
      Rect.fromLTRB(
        leftWidth - overlap,
        0,
        size.width - rightWidth + overlap,
        size.height,
      ),
      paint,
    );
    for (final (image, left, width, alignY) in [
      (leftImage, 0.0, leftWidth, leftEdgeY),
      (rightImage, size.width - rightWidth, rightWidth, rightEdgeY),
    ]) {
      canvas.drawImageRect(
        image,
        Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
        _edgeRect(image, left, width, alignY, size.height),
        paint,
      );
    }
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final sigma = shadow.blurSigma;
    // Shadow colour reaching well past the paper, so the blur near the
    // outline has shadow to pull in from on every side.
    final outer = rect.inflate(sigma * 3 + shadow.offset.distance + 1);
    canvas.saveLayer(rect, Paint()..blendMode = BlendMode.srcATop);
    canvas.saveLayer(
      outer,
      Paint()
        ..imageFilter = ImageFilter.blur(
          sigmaX: sigma,
          sigmaY: sigma,
          tileMode: TileMode.decal,
        ),
    );
    canvas.drawRect(outer, Paint()..color = shadow.color);
    canvas.translate(shadow.offset.dx, shadow.offset.dy);
    _paintOutline(
      canvas,
      size,
      Paint()
        ..blendMode = BlendMode.dstOut
        ..filterQuality = FilterQuality.medium,
    );
    canvas.restore();
    canvas.restore();
  }

  @override
  bool shouldRepaint(_InnerShadowPainter old) =>
      old.shadow != shadow ||
      old.leftImage != leftImage ||
      old.rightImage != rightImage ||
      old.leftWidth != leftWidth ||
      old.rightWidth != rightWidth ||
      old.leftEdgeY != leftEdgeY ||
      old.rightEdgeY != rightEdgeY ||
      old.overlap != overlap;
}
