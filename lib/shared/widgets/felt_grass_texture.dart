import 'dart:ui' as ui show Image;

import 'package:material_ui/material_ui.dart';

import 'texture_cache.dart';

/// Tiles the seamless felt grass texture over whatever is beneath it with
/// [BlendMode.overlay], one texture pixel per device pixel so it stays
/// sharp on any screen. Used on the Bubble Shooter hills, the Number Race
/// track and the level maps. The texture is centred on mid-grey, so it adds
/// felt grain without lightening or darkening the hill colours overall.
class FeltGrassTexture extends StatelessWidget {
  const FeltGrassTexture({super.key});

  static const _grassTexture =
      'assets/games/bubble_shooter/background/grass_felt_tile.jpg';

  @override
  Widget build(BuildContext context) {
    return TextureBuilder(
      asset: _grassTexture,
      builder: (context, image) {
        if (image == null) return const SizedBox.shrink();
        return CustomPaint(
          painter: _FeltGrassTexturePainter(
            image,
            1 / MediaQuery.devicePixelRatioOf(context),
          ),
        );
      },
    );
  }
}

class _FeltGrassTexturePainter extends CustomPainter {
  _FeltGrassTexturePainter(this.image, this.scale);

  final ui.Image image;

  /// Logical pixels per texture pixel.
  final double scale;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..blendMode = BlendMode.overlay
        ..filterQuality = FilterQuality.medium
        ..shader = ImageShader(
          image,
          TileMode.repeated,
          TileMode.repeated,
          Matrix4.diagonal3Values(scale, scale, 1).storage,
          filterQuality: FilterQuality.medium,
        ),
    );
  }

  @override
  bool shouldRepaint(_FeltGrassTexturePainter old) =>
      old.image != image || old.scale != scale;
}
