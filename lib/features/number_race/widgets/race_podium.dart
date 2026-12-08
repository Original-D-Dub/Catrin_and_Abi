import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../shared/widgets/texture_cache.dart';
import '../models/number_race_models.dart';
import 'animated_racer_sprite.dart';

/// The 1st/2nd/3rd podium on the race's success screen: three wooden
/// crates with metal numbers (podium-metal-numbers720.png), each racer
/// standing on its crate with its name beneath, the player's racer marked
/// by a star, and a glint sweeping across the metal numbers.
class RacePodium extends StatefulWidget {
  final List<RaceCharacter> standings;
  final RaceCharacter? playerCharacter;
  final AppLocalizations localizer;

  const RacePodium({
    super.key,
    required this.standings,
    required this.playerCharacter,
    required this.localizer,
  });

  @override
  State<RacePodium> createState() => _RacePodiumState();
}

class _RacePodiumState extends State<RacePodium>
    with SingleTickerProviderStateMixin {
  static const String _podiumAsset =
      'assets/games/number_race/podium-metal-numbers720.png';

  /// White where the metal numbers are, transparent elsewhere — the glint
  /// is drawn only through it. Generated from the podium image (same
  /// 720 × 241 size).
  static const String _maskAsset =
      'assets/games/number_race/podium-metal-numbers720-mask.png';

  /// Source image size.
  static const double _imageW = 720;
  static const double _imageH = 241;

  /// Layout width before the success screen's FittedBox scales it.
  static const double _width = 360;
  static const double _k = _width / _imageW;
  static const double _podiumH = _imageH * _k;

  static const double _racerSize = 64;
  static const double _nameGap = 4;
  static const double _nameH = 20;

  /// Each place's crate in the image (source pixels): left, right and the
  /// top of its lid — 1st in the middle, 2nd on the left, 3rd on the right.
  static const List<({double left, double right, double top})> _crates = [
    (left: 238, right: 487, top: 3),
    (left: 3, right: 237, top: 72),
    (left: 487, right: 719, top: 98),
  ];

  /// Each place's metal number in the image (source pixels): "1", "2", "3".
  /// The glint sweeps across this box.
  static const List<Rect> _digits = [
    Rect.fromLTRB(318, 50, 392, 165),
    Rect.fromLTRB(95, 105, 172, 200),
    Rect.fromLTRB(553, 125, 627, 201),
  ];

  // Drives the numbers' glint sweep — one shared controller, with each
  // number offset a third of a cycle apart so they don't all flash at once.
  late final AnimationController _glintController;

  @override
  void initState() {
    super.initState();
    _glintController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 5600),
    )..repeat();
  }

  @override
  void dispose() {
    _glintController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final standings = widget.standings;
    final playerCharacter = widget.playerCharacter;
    final localizer = widget.localizer;

    return SizedBox(
      width: _width,
      height: _racerSize + _podiumH + _nameGap + _nameH,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // The crates.
          Positioned(
            left: 0,
            top: _racerSize,
            width: _width,
            height: _podiumH,
            child: Image.asset(_podiumAsset, fit: BoxFit.fill),
          ),

          // Glint over the metal numbers only, in its own layer so the
          // sweep repaints nothing else.
          Positioned(
            left: 0,
            top: _racerSize,
            width: _width,
            height: _podiumH,
            child: IgnorePointer(
              child: RepaintBoundary(
                child: TextureBuilder(
                  asset: _maskAsset,
                  builder: (context, mask) => mask == null
                      ? const SizedBox.shrink()
                      : CustomPaint(
                          painter: _NumberGlintPainter(
                            glint: _glintController,
                            mask: mask,
                            digits: _digits,
                            imageSize: const Size(_imageW, _imageH),
                          ),
                        ),
                ),
              ),
            ),
          ),

          for (var place = 0; place < 3; place++) ...[
            // Racer standing on its crate's lid.
            Positioned(
              left: _centreX(place) - _racerSize / 2,
              top: _crates[place].top * _k,
              width: _racerSize,
              height: _racerSize,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  AnimatedRacerSprite(
                    character: standings[place],
                    size: _racerSize,
                    playing: false,
                  ),
                  if (standings[place] == playerCharacter)
                    const Positioned(
                      top: -8,
                      right: -6,
                      child: Icon(
                        Icons.star,
                        color: AppColors.accentYellow,
                        size: 22,
                      ),
                    ),
                ],
              ),
            ),
            // Name under its crate; all three names line up in one row.
            Positioned(
              left: _crates[place].left * _k,
              width: (_crates[place].right - _crates[place].left) * _k,
              top: _racerSize + _podiumH + _nameGap,
              height: _nameH,
              child: Text(
                localizer(standings[place].nameKey),
                textAlign: TextAlign.center,
                maxLines: 1,
                style: const TextStyle(
                  fontFamily: 'Quicksand',
                  fontSize: AppSizes.fontSizeSmall,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  static double _centreX(int place) =>
      (_crates[place].left + _crates[place].right) / 2 * _k;
}

/// The podium's glint: a narrow white highlight band sweeping diagonally
/// across each metal number, from top left to bottom right, on a loop, a
/// third of a cycle apart, drawn
/// only where [mask] is opaque (the numbers), so the wood never shines.
///
/// The sweep travels across a wider range than the number itself, so most
/// of each loop it's off the number entirely — a brief glint rather than a
/// constant shimmer. A soft white band with a brighter centre line, so it
/// reads clearly against the polished metal.
class _NumberGlintPainter extends CustomPainter {
  _NumberGlintPainter({
    required this.glint,
    required this.mask,
    required this.digits,
    required this.imageSize,
  }) : super(repaint: glint);

  /// Half the band's thickness along the diagonal, in alignment units
  /// (the number's full diagonal runs from -1 to 1 on each axis).
  static const double _bandHalfWidth = 0.25;

  final Animation<double> glint;
  final ui.Image mask;

  /// Each place's number box in source-image pixels.
  final List<Rect> digits;
  final Size imageSize;

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / imageSize.width;
    final sy = size.height / imageSize.height;
    final bounds = Offset.zero & size;

    canvas.saveLayer(bounds, Paint());
    for (var place = 0; place < digits.length; place++) {
      final d = digits[place];
      final rect = Rect.fromLTRB(
        d.left * sx,
        d.top * sy,
        d.right * sx,
        d.bottom * sy,
      );
      // The band's centre travels along the number's diagonal, from beyond
      // its top-left corner (-1, -1) to beyond its bottom-right (1, 1). The
      // gradient runs along that diagonal too, so the band itself lies
      // across it (bottom-left to top-right) as it sweeps down and right.
      final t = (glint.value + place / 3) % 1.0;
      final pos = -2.5 + t * 6.0;
      const halfWidth = _bandHalfWidth;
      canvas.drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment(pos - halfWidth, pos - halfWidth),
            end: Alignment(pos + halfWidth, pos + halfWidth),
            colors: [
              Colors.transparent,
              Colors.white.withValues(alpha: 0.35),
              Colors.white.withValues(alpha: 0.85),
              Colors.white.withValues(alpha: 0.35),
              Colors.transparent,
            ],
            stops: const [0.0, 0.3, 0.5, 0.7, 1.0],
          ).createShader(rect),
      );
    }
    // Keep the glint only where the mask (the metal numbers) is opaque.
    canvas.drawImageRect(
      mask,
      Offset.zero & Size(mask.width.toDouble(), mask.height.toDouble()),
      bounds,
      Paint()
        ..blendMode = BlendMode.dstIn
        ..filterQuality = FilterQuality.medium,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_NumberGlintPainter old) =>
      old.mask != mask || old.glint != glint;
}
