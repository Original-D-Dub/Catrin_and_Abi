import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../shared/widgets/felt_grass_texture.dart';
import '../../../shared/widgets/felt_sky_decoration.dart';
import '../../../shared/widgets/paper_texture_overlay.dart';
import '../../../shared/widgets/torn_paper_panel.dart';
import '../models/number_race_models.dart';
import 'race_grandstand.dart';
import 'running_track.dart';

/// The racer select screen: felt sky and grandstand across the top, the
/// running track, and a tile for each racer on the felt grass.
///
/// Drawn full-bleed (outside the SafeArea) so the sky reaches the top edge
/// behind the app bar and the grass the bottom edge; it pads its own
/// content clear of the app bar, notch and home indicator.
class RaceCharacterSelect extends StatefulWidget {
  const RaceCharacterSelect({
    super.key,
    required this.localizer,
    required this.pendingCharacter,
    required this.onCharacterTapped,
  });

  /// Felt meadow green under the grass texture, matching the level map.
  static const Color meadowGreen = Color(0xFF65A94F);

  final AppLocalizations localizer;

  /// The racer just tapped, shown tinted until the level map appears.
  final RaceCharacter? pendingCharacter;

  final ValueChanged<RaceCharacter> onCharacterTapped;

  @override
  State<RaceCharacterSelect> createState() => _RaceCharacterSelectState();
}

class _RaceCharacterSelectState extends State<RaceCharacterSelect>
    with SingleTickerProviderStateMixin {
  /// Time each racer's tile spends pulsing before handing on to the next.
  static const Duration pulsePerRacer = Duration(milliseconds: 900);

  /// Rest after the last racer's pulse before the round starts again.
  static const Duration pulsePause = Duration(seconds: 4);

  /// One whole round: every racer's pulse, then the pause.
  static final Duration pulseCycle =
      pulsePerRacer * RaceCharacter.values.length + pulsePause;

  /// Drives the racers' portraits and names pulsing in turn: one cycle
  /// pulses every racer once, top to bottom.
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: pulseCycle,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _pulse
        ..stop()
        ..value = 0;
    } else if (!_pulse.isAnimating) {
      _pulse.repeat();
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final localizer = widget.localizer;
    final safe = MediaQuery.paddingOf(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        // Felt grass behind the whole screen, matching the level map's
        // meadow. It fills the screen whatever the scroll position, so the
        // grass always reaches the bottom edge.
        const ColoredBox(color: RaceCharacterSelect.meadowGreen),
        const IgnorePointer(child: FeltGrassTexture()),
        LayoutBuilder(
          builder: (context, constraints) {
            // Where the grandstand's railing (and the grass) begins.
            final grandstandBottom =
                safe.top +
                AppSizes.paddingMedium +
                RaceGrandstand.heightFor(context);
            final tileHeight = _CharacterCard.heightFor(context);
            // The tiles, the gap after each, and the bottom padding.
            final tilesBlock =
                RaceCharacter.values.length *
                    (tileHeight + AppSizes.spacingMedium) +
                AppSizes.paddingMedium +
                safe.bottom;
            // Gap between the railing and the first tile: 32px when
            // there's room. On shorter screens it shrinks, then goes
            // negative so the tiles ride up over the crowd, until the
            // first tile's top is 32px below the top of the stand. Only
            // past that does the screen have to scroll.
            const maxGap = 32.0;
            final minGap = -(RaceGrandstand.standHeightFor(context) - 32);
            final gap = (constraints.maxHeight - grandstandBottom - tilesBlock)
                .clamp(minGap, maxGap);
            return SingleChildScrollView(
              // No overscroll bounce, which would show grass above the sky.
              physics: const ClampingScrollPhysics(),
              child: Stack(
                children: [
                  // Felt sky behind the jumbotron, running edge to edge and
                  // up under the app bar; the grandstand's railing meets
                  // the grass.
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 0,
                    child: Container(
                      padding: EdgeInsets.only(
                        top: safe.top + AppSizes.paddingMedium,
                      ),
                      decoration: const FeltSkyDecoration(),
                      child: RaceGrandstand(
                        message: localizer('number_race.choose_character'),
                      ),
                    ),
                  ),
                  // Race track along the top of the grass: from the
                  // grandstand's railing down to the middle of the first
                  // (Gary's) tile, edge to edge behind the tiles. Gone if
                  // the tiles ride up far enough to hide it.
                  Positioned(
                    left: 0,
                    right: 0,
                    top: grandstandBottom,
                    height: max(0.0, gap + tileHeight / 2),
                    child: const RunningTrack(),
                  ),
                  // Last, so the tiles paint over the crowd when they
                  // overlap it.
                  Padding(
                    padding: EdgeInsets.only(
                      top: grandstandBottom + gap,
                      left: safe.left + AppSizes.paddingLarge,
                      right: safe.right + AppSizes.paddingLarge,
                      bottom: safe.bottom + AppSizes.paddingMedium,
                    ),
                    child: Column(
                      children: [
                        for (final character in RaceCharacter.values) ...[
                          _CharacterCard(
                            character: character,
                            label: localizer(character.nameKey),
                            selected: widget.pendingCharacter == character,
                            onTap: () => widget.onCharacterTapped(character),
                            pulse: _pulse,
                          ),
                          const SizedBox(height: AppSizes.spacingMedium),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

class _CharacterCard extends StatelessWidget {
  final RaceCharacter character;
  final String label;
  final VoidCallback onTap;

  /// Cycles 0→1 once per round of pulses: the racers' portraits and names
  /// pulse in [RaceCharacter] order, then all rest until the round ends.
  final Animation<double> pulse;

  /// Just tapped: the tile's background takes a blue tint.
  final bool selected;

  const _CharacterCard({
    required this.character,
    required this.label,
    required this.onTap,
    required this.pulse,
    this.selected = false,
  });

  /// Opacity of the paper, letting a little of the grass show through.
  static const double _paperOpacity = 0.92;

  /// Slices of the tall torn-edge images used for each racer's left and
  /// right edges (-1 top to 1 bottom), far apart so no two edges match.
  static const Map<RaceCharacter, (double, double)> _edgeSlices = {
    RaceCharacter.gary: (-0.85, 0.55),
    RaceCharacter.pero: (0.05, -0.9),
    RaceCharacter.jamjam: (0.9, -0.15),
  };

  /// Inner shadow: 16% black, 8px blur, cast at 45° (light from the top
  /// right, so the shadow sits along the top and right inside edges),
  /// 4px distance.
  static final BoxShadow _innerShadow = BoxShadow(
    color: Colors.black.withValues(alpha: 0.16),
    blurRadius: 8,
    offset: Offset.fromDirection(3 * pi / 4, 4),
  );

  /// How much bigger the portrait and name grow at the peak of a pulse.
  static const double _pulseGrowth = 0.10;

  /// Scale of this racer's portrait and name at [t] in the pulse cycle:
  /// growing to 1 + [_pulseGrowth] and back during this racer's turn, and
  /// 1 the rest of the time (other racers' turns and the pause).
  double _pulseScale(double t) {
    final cycle = _RaceCharacterSelectState.pulseCycle.inMicroseconds;
    final perRacer = _RaceCharacterSelectState.pulsePerRacer.inMicroseconds;
    final slot = t * cycle / perRacer - character.index;
    if (slot < 0 || slot >= 1) return 1;
    return 1 + _pulseGrowth * sin(pi * slot);
  }

  /// Patch of the paper tile each racer's texture starts on.
  static const Map<RaceCharacter, Offset> _textureOffsets = {
    RaceCharacter.gary: Offset(0.1, 0.2),
    RaceCharacter.pero: Offset(0.55, 0.7),
    RaceCharacter.jamjam: Offset(0.8, 0.35),
  };

  /// Side of a (non-Gary) portrait: Gary's is larger, but his smaller
  /// padding keeps his tile the same height.
  static double portraitSizeFor(BuildContext context) =>
      MediaQuery.sizeOf(context).width > 600 ? 120.0 : 80.0;

  /// Height of every tile. The name is shorter than the portrait, so the
  /// portrait sets it.
  static double heightFor(BuildContext context) =>
      portraitSizeFor(context) + 2 * AppSizes.paddingMedium;

  @override
  Widget build(BuildContext context) {
    final isWideDevice = MediaQuery.sizeOf(context).width > 600;
    final portraitSize = portraitSizeFor(context);
    // Gary and Pero's artwork faces left; flip it so all three racers face
    // the same way.
    final flip = character != RaceCharacter.jamjam;
    // Gary gets half the padding around him, and his portrait takes the
    // space it frees, so his tile stays the same height as the others.
    final isGary = character == RaceCharacter.gary;
    final padding = isGary
        ? AppSizes.paddingMedium / 2
        : AppSizes.paddingMedium;
    final portrait = isGary
        ? portraitSize + AppSizes.paddingMedium
        : portraitSize;
    // Gary's artwork has ~12% empty space above and below him; scaling it
    // up trims that so he fills his portrait.
    final imageScale = isGary ? 1.15 : 1.0;
    final (leftEdgeY, rightEdgeY) = _edgeSlices[character]!;
    final portraitImage = SizedBox(
      width: portrait,
      height: portrait,
      child: Transform.scale(
        scale: imageScale,
        child: Transform.flip(
          flipX: flip,
          child: Image.asset(character.assetPath, fit: BoxFit.contain),
        ),
      ),
    );
    // Gary's wider portrait and smaller padding even out, so all three
    // names start at the same point.
    final gap = SizedBox(
      width:
          AppSizes.spacingLarge -
          (portrait - portraitSize) +
          (AppSizes.paddingMedium - padding),
    );
    final name = Text(
      label,
      style: TextStyle(
        fontFamily: 'OpenDyslexic',
        fontSize: isWideDevice ? 30 : AppSizes.fontSizeHeading,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
      ),
    );
    return GestureDetector(
      onTap: onTap,
      // Just tapped: the paper fades to a blue tint.
      child: TweenAnimationBuilder<Color?>(
        duration: const Duration(milliseconds: 150),
        tween: ColorTween(
          end: AppColors.catrinBlue.withValues(alpha: selected ? 0.35 : 0),
        ),
        builder: (context, tint, child) => TornPaperPanel(
          opacity: _paperOpacity,
          tint: tint,
          shadow: BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 6,
            offset: const Offset(2, 3),
          ),
          innerShadow: _innerShadow,
          leftEdgeY: leftEdgeY,
          rightEdgeY: rightEdgeY,
          texture: PaperTextureOverlay(
            blendMode: BlendMode.srcATop,
            textureOffset: _textureOffsets[character],
          ),
          child: child!,
        ),
        child: Padding(
          padding: EdgeInsets.all(padding),
          child: AnimatedBuilder(
            animation: pulse,
            builder: (context, _) {
              final scale = _pulseScale(pulse.value);
              return Row(
                children: [
                  Transform.scale(scale: scale, child: portraitImage),
                  gap,
                  Expanded(
                    child: Transform.scale(
                      scale: scale,
                      alignment: Alignment.centerLeft,
                      child: name,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
