import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Seamless 256×256 paper tile, repeated at its native size (1 image pixel
/// = 1 logical pixel) so the grain looks the same on every screen size.
const String _paperTexture = 'assets/backgrounds/paper-texture-tile.png';

/// Opacity of [_paperTexture] over the background beneath it.
const double _paperOpacity = 0.5;

/// Lighter texture on phones (screen's shorter side < [_phoneBreakpoint]).
const double _phonePaperOpacity = 0.45;
const double _phoneBreakpoint = 600;

/// [_paperOpacity], or [_phonePaperOpacity] on phones. Uses the screen's
/// shorter side, so it doesn't change on rotation.
double _currentPaperOpacity() {
  final view = ui.PlatformDispatcher.instance.implicitView;
  if (view == null) return _paperOpacity;
  final shortSide = (view.physicalSize / view.devicePixelRatio).shortestSide;
  return shortSide < _phoneBreakpoint ? _phonePaperOpacity : _paperOpacity;
}

/// Paints [_paperTexture] over whatever is beneath it with
/// [BlendMode.overlay] at [_paperOpacity] ([_phonePaperOpacity] on phones),
/// tiled across its area at the
/// tile's native size. Used behind the content of the success overlays and
/// on paper panels/buttons to give them a paper look.
///
/// With [BlendMode.srcATop] (paper panels), an opaque white layer is laid
/// down first — clipped to the paper's shape like the texture — so the
/// texture always sits on white paper.
///
/// When [textureOffset] is set, the tiling is shifted by that fraction
/// (0–1 on each axis) of a tile, so several widgets given different offsets
/// each start on a different patch of paper.
///
/// When [coverScreen] is true, it instead paints the whole screen — edge
/// to edge, including the safe-area insets (status bar / home indicator
/// strips) — wherever this widget sits and even outside its own bounds,
/// with the tiling anchored to the screen's top-left. Place it where
/// nothing between it and the screen edges clips its painting.
class PaperTextureOverlay extends StatefulWidget {
  const PaperTextureOverlay({
    super.key,
    this.textureOffset,
    this.asset = _paperTexture,
    this.blendMode = BlendMode.overlay,
    this.coverScreen = false,
    this.opacity,
  });

  /// Texture image to paint; defaults to [_paperTexture].
  final String asset;

  /// How the texture blends with what's beneath it.
  final BlendMode blendMode;

  /// Paint the whole screen, safe areas included, not just this widget.
  final bool coverScreen;

  /// Texture opacity, overriding the default (50%, or 45% on phones).
  final double? opacity;

  /// Fractional shift (0–1 on each axis, as a fraction of one tile) of the
  /// tiling, so neighbouring widgets show different patches. Null = no shift.
  final Offset? textureOffset;

  @override
  State<PaperTextureOverlay> createState() => _PaperTextureOverlayState();
}

class _PaperTextureOverlayState extends State<PaperTextureOverlay> {
  ImageStream? _stream;
  ImageInfo? _image;
  late final ImageStreamListener _listener = ImageStreamListener((info, _) {
    if (!mounted) return;
    setState(() {
      _image?.dispose();
      _image = info;
    });
  }, onError: (error, _) => debugPrint('Paper texture failed to load: $error'));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolve();
  }

  @override
  void didUpdateWidget(PaperTextureOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.asset != widget.asset) _resolve();
  }

  void _resolve() {
    final stream = AssetImage(
      widget.asset,
    ).resolve(createLocalImageConfiguration(context));
    if (stream.key != _stream?.key) {
      _stream?.removeListener(_listener);
      _stream = stream..addListener(_listener);
    }
  }

  @override
  void dispose() {
    _stream?.removeListener(_listener);
    _image?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final image = _image?.image;
    if (image == null) return const SizedBox.shrink();
    if (widget.coverScreen) {
      // The full screen size from the view itself, unaffected by any
      // SafeArea or padding this widget sits inside.
      final view = View.of(context);
      MediaQuery.sizeOf(context); // Rebuild on rotation / resize.
      return IgnorePointer(
        child: _ScreenTexture(
          image: image,
          blendMode: widget.blendMode,
          screenSize: view.physicalSize / view.devicePixelRatio,
        ),
      );
    }
    return IgnorePointer(
      child: CustomPaint(
        size: Size.infinite,
        painter: _PaperTexturePainter(
          image,
          widget.textureOffset,
          widget.opacity,
          widget.blendMode,
        ),
      ),
    );
  }
}

class _PaperTexturePainter extends CustomPainter {
  _PaperTexturePainter(
    this.image,
    this.textureOffset,
    this.opacity,
    this.blendMode,
  );

  final double? opacity;

  final ui.Image image;
  final Offset? textureOffset;
  final BlendMode blendMode;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.clipRect(rect);
    final offset = textureOffset ?? Offset.zero;
    _paintTexture(
      canvas,
      rect,
      image,
      blendMode,
      -offset.dx.clamp(0.0, 1.0) * image.width,
      -offset.dy.clamp(0.0, 1.0) * image.height,
      opacity: opacity,
    );
  }

  @override
  bool shouldRepaint(_PaperTexturePainter oldDelegate) =>
      oldDelegate.image != image ||
      oldDelegate.textureOffset != textureOffset ||
      oldDelegate.blendMode != blendMode ||
      oldDelegate.opacity != opacity;
}

/// Fills its parent but paints the texture over the whole screen, located
/// from its own position on screen.
class _ScreenTexture extends LeafRenderObjectWidget {
  const _ScreenTexture({
    required this.image,
    required this.blendMode,
    required this.screenSize,
  });

  final ui.Image image;
  final BlendMode blendMode;
  final Size screenSize;

  @override
  _RenderScreenTexture createRenderObject(BuildContext context) =>
      _RenderScreenTexture(image, blendMode, screenSize);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderScreenTexture renderObject,
  ) {
    renderObject
      ..image = image
      ..blendMode = blendMode
      ..screenSize = screenSize;
  }
}

class _RenderScreenTexture extends RenderBox {
  _RenderScreenTexture(this._image, this._blendMode, this._screenSize);

  ui.Image _image;
  set image(ui.Image value) {
    if (value == _image) return;
    _image = value;
    markNeedsPaint();
  }

  BlendMode _blendMode;
  set blendMode(BlendMode value) {
    if (value == _blendMode) return;
    _blendMode = value;
    markNeedsPaint();
  }

  Size _screenSize;
  set screenSize(Size value) {
    if (value == _screenSize) return;
    _screenSize = value;
    markNeedsPaint();
  }

  @override
  bool get sizedByParent => true;

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  @override
  void paint(PaintingContext context, Offset offset) {
    // The screen's rect in this box's paint coordinates.
    final screen = (offset - localToGlobal(Offset.zero)) & _screenSize;
    _paintTexture(
      context.canvas,
      screen,
      _image,
      _blendMode,
      screen.left,
      screen.top,
    );
  }
}

/// Fills [rect] with [image] repeated at native size, its tiling origin at
/// ([dx], [dy]), blended with [blendMode] at the current paper opacity.
/// On paper ([BlendMode.srcATop]) a white layer goes down first.
void _paintTexture(
  Canvas canvas,
  Rect rect,
  ui.Image image,
  BlendMode blendMode,
  double dx,
  double dy, {
  double? opacity,
}) {
  if (blendMode == BlendMode.srcATop) {
    canvas.drawRect(
      rect,
      Paint()
        ..color = const Color(0xFFFFFFFF)
        ..blendMode = BlendMode.srcATop,
    );
  }
  canvas.drawRect(rect, _tilePaint(image, blendMode, dx, dy, opacity));
}

Paint _tilePaint(
  ui.Image image,
  BlendMode blendMode,
  double dx,
  double dy,
  double? opacity,
) =>
    Paint()
      ..shader = ImageShader(
        image,
        TileMode.repeated,
        TileMode.repeated,
        Matrix4.translationValues(dx, dy, 0).storage,
        filterQuality: FilterQuality.medium,
      )
      ..color = Color.fromRGBO(0, 0, 0, opacity ?? _currentPaperOpacity())
      ..blendMode = blendMode;
