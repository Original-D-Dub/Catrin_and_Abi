import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../models/number_race_models.dart';
import 'animated_racer_sprite.dart';

/// Dusty, stony colour for the race track's play area — the original
/// 0xA89E90 stone tone with its distance to white shrunk to a third (i.e.
/// three times lighter), keeping the same warm hue.
const Color _trackBackground = Color(0xFFE2DFDA);

/// The three-lane race track in the game: lane dividers, finish flags and
/// the racers, who slide along (walking as they go) when their progress
/// changes.
///
/// Sits in its own [RepaintBoundary], so the slide and the walk cycle
/// repaint only the track, not the question box or answer buttons around
/// it.
class RaceTrackLanes extends StatefulWidget {
  final Map<RaceCharacter, int> progress;

  /// Spaces from start to finish line.
  final int raceLength;

  const RaceTrackLanes({
    super.key,
    required this.progress,
    required this.raceLength,
  });

  @override
  State<RaceTrackLanes> createState() => _RaceTrackLanesState();
}

class _RaceTrackLanesState extends State<RaceTrackLanes> {
  // Matches the AnimatedPositioned duration below, so the walk-cycle
  // animation plays for exactly as long as the racer is actually sliding
  // along the track, then holds on the current frame once it stops. Slowed
  // to twice the original speed to give the player time to see the legs
  // move.
  static const _moveDuration = Duration(milliseconds: 1000);

  late Map<RaceCharacter, int> _previousProgress;
  final Set<RaceCharacter> _moving = {};
  final Map<RaceCharacter, Timer> _moveTimers = {};

  @override
  void initState() {
    super.initState();
    _previousProgress = Map.of(widget.progress);
  }

  @override
  void didUpdateWidget(covariant RaceTrackLanes oldWidget) {
    super.didUpdateWidget(oldWidget);
    for (final character in RaceCharacter.values) {
      final previous = _previousProgress[character] ?? 0;
      final current = widget.progress[character] ?? 0;
      if (current == previous) continue;

      _moving.add(character);
      _moveTimers[character]?.cancel();
      _moveTimers[character] = Timer(_moveDuration, () {
        if (!mounted) return;
        setState(() => _moving.remove(character));
      });
    }
    _previousProgress = Map.of(widget.progress);
  }

  @override
  void dispose() {
    for (final timer in _moveTimers.values) {
      timer.cancel();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Container(
        width: double.infinity,
        decoration: const BoxDecoration(color: _trackBackground),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final trackWidth = constraints.maxWidth;
            final laneCount = RaceCharacter.values.length;
            final laneHeight = constraints.maxHeight / laneCount;
            final charSize = (laneHeight * 0.7).clamp(32.0, 128.0);

            return Stack(
              clipBehavior: Clip.none,
              children: [
                // Lane dividers
                for (int i = 1; i < laneCount; i++)
                  Positioned(
                    left: 0,
                    right: 0,
                    top: laneHeight * i,
                    child: Container(
                      height: 2,
                      color: Colors.white.withValues(alpha: 0.6),
                    ),
                  ),

                // Finish flags
                for (int i = 0; i < laneCount; i++)
                  Positioned(
                    top: laneHeight * i,
                    right: 4,
                    width: 32,
                    height: laneHeight,
                    child: const Center(
                      child: Icon(
                        Icons.flag,
                        color: AppColors.accentRed,
                        size: 26,
                      ),
                    ),
                  ),

                // Racers
                for (final character in RaceCharacter.values)
                  AnimatedPositioned(
                    duration: _moveDuration,
                    curve: Curves.easeOut,
                    left:
                        (widget.progress[character]! / widget.raceLength) *
                        (trackWidth - charSize),
                    top:
                        RaceCharacter.values.indexOf(character) * laneHeight +
                        (laneHeight - charSize) / 2,
                    child: SizedBox(
                      width: charSize,
                      height: charSize,
                      child: AnimatedRacerSprite(
                        character: character,
                        size: charSize,
                        playing: _moving.contains(character),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
