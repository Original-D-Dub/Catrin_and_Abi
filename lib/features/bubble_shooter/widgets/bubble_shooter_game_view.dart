import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/game_header_bar.dart';
import '../providers/bubble_shooter_provider.dart';
import 'bubble_shooter_board.dart';

/// The level being played: the header (back, score, level and, in a speed
/// round, the countdown) over the board.
///
/// The countdown listens to [BubbleShooterProvider.secondsLeft] on its own,
/// so its once-a-second tick rebuilds just the time text, not the screen.
class BubbleShooterGameView extends StatelessWidget {
  const BubbleShooterGameView({super.key, required this.provider});

  final BubbleShooterProvider provider;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 8),
        GameHeaderBar(
          onBack: () {
            provider.stopGame();
            provider.showLevelSelection();
          },
          scoreValue: '${provider.score}',
          levelNumber: provider.currentLevel.number,
          centerContent: provider.isSpeedRound
              ? ValueListenableBuilder<int>(
                  valueListenable: provider.secondsLeft,
                  builder: (context, seconds, _) => GameTimerDisplay(
                    formattedTime: GameTimerDisplay.format(
                      Duration(seconds: seconds),
                    ),
                  ),
                )
              : null,
        ),
        const SizedBox(height: 8),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: LayoutBuilder(
              builder: (context, constraints) {
                // Keep the board from getting too wide on landscape tablets,
                // so bubbles don't get huge and rows stay visible.
                final width = constraints.maxWidth.clamp(
                  0.0,
                  constraints.maxHeight / 1.15,
                );
                return Center(
                  child: SizedBox(
                    width: width,
                    height: constraints.maxHeight,
                    child: BubbleShooterBoard(
                      provider: provider,
                      width: width,
                      height: constraints.maxHeight,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
