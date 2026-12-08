import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../shared/widgets/game_header_bar.dart';
import '../../../shared/widgets/game_success_overlay.dart';
import '../providers/number_race_provider.dart';
import 'race_podium.dart';

/// The end-of-race success screen: the heading and summary line for the
/// player's own place, their time on a timed level, and the podium.
class RaceResultOverlay extends StatelessWidget {
  const RaceResultOverlay({
    super.key,
    required this.provider,
    required this.localizer,
    required this.locale,
    required this.onPlayAgain,
    required this.onNextLevel,
    required this.onChangeLevel,
  });

  final NumberRaceProvider provider;
  final AppLocalizations localizer;
  final String locale;
  final VoidCallback onPlayAgain;
  final VoidCallback onNextLevel;
  final VoidCallback onChangeLevel;

  @override
  Widget build(BuildContext context) {
    // Where the player's own racer finished (0 = 1st, 1 = 2nd, 2 = 3rd) —
    // the heading and summary line depend on the player's own result, not
    // just on winning the race (every game ends once the player scores 5).
    final playerPosition = provider.standings.indexOf(
      provider.playerCharacter!,
    );
    final summaryKey = switch (playerPosition) {
      0 => 'number_race.success_summary',
      1 => 'number_race.success_summary_second',
      _ => 'number_race.success_summary_third',
    };
    final cameThird = playerPosition == 2;

    return GameSuccessOverlay(
      gameId: 'number_race',
      locale: locale,
      scoreStyle: SuccessScoreStyle.custom,
      score: provider.score,
      customScoreLine: localizer(
        summaryKey,
      ).replaceAll('{character}', localizer(provider.playerCharacter!.nameKey)),
      headingOverride: cameThird ? localizer('general.try_again') : null,
      successAudioNameOverride: cameThird ? 'try_again' : null,
      showPersonalBest: true,
      isNewPersonalBest: provider.lastResult?.isNewPersonalBest ?? false,
      personalBest: provider.lastResult?.personalBest,
      personalBestSuffix: provider.isTimedLevel
          ? localizer('number_race.time_suffix')
          : localizer('number_race.attempts_suffix'),
      onPlayAgain: onPlayAgain,
      // Only a 1st or 2nd place moves the player on.
      onNextLevel: !cameThird && provider.level < NumberRaceProvider.totalLevels
          ? onNextLevel
          : null,
      onChangeLevel: onChangeLevel,
      centerExtraContent: true,
      extraContent: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (provider.isTimedLevel) ...[
            _TimeResult(elapsed: provider.elapsedTime, localizer: localizer),
            const SizedBox(height: AppSizes.spacingMedium),
          ],
          // Scaled up to the same width as the Play Again button below
          // (min(680, screen width) minus its own horizontal padding), so
          // the podium reads as a prominent centrepiece rather than a small
          // aside.
          LayoutBuilder(
            builder: (context, constraints) {
              const buttonContentWidth = 680.0 - AppSizes.paddingLarge * 2;
              final podiumWidth = min(constraints.maxWidth, buttonContentWidth);
              return SizedBox(
                width: podiumWidth,
                child: FittedBox(
                  fit: BoxFit.fitWidth,
                  child: RacePodium(
                    standings: provider.standings,
                    playerCharacter: provider.playerCharacter,
                    localizer: localizer,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Shows the player's completion time at the top of the success screen,
/// above the podium, for a timed level (the last level of each section).
class _TimeResult extends StatelessWidget {
  final Duration elapsed;
  final AppLocalizations localizer;

  const _TimeResult({required this.elapsed, required this.localizer});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSizes.paddingLarge,
        vertical: AppSizes.spacingSmall,
      ),
      decoration: BoxDecoration(
        color: AppColors.timeContainer,
        borderRadius: BorderRadius.circular(AppSizes.borderRadiusLarge),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.timer, color: Colors.white, size: 22),
          const SizedBox(width: 8),
          Text(
            '${localizer('number_race.your_time')} '
            '${GameTimerDisplay.format(elapsed)}',
            style: const TextStyle(
              fontFamily: 'Quicksand',
              fontSize: AppSizes.fontSizeLarge,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
