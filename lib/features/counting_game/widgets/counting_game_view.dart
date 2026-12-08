import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../shared/services/audio_service.dart';
import '../../../shared/widgets/game_header_bar.dart';
import '../providers/counting_game_provider.dart';
import 'counting_answer_row.dart';
import 'counting_play_area.dart';
import 'counting_question_panel.dart';

/// The level being played: header, question, play area, "Try again" and
/// the BSL answer buttons.
///
/// Owns the pause after an answer tap, so that pause rebuilds only this
/// view, not the screen's overlays, app bar or background. On timed levels
/// the clock in the header listens to [CountingGameProvider.secondsLeft]
/// on its own, so its once-a-second tick rebuilds just the time text.
class CountingGameView extends StatefulWidget {
  const CountingGameView({
    super.key,
    required this.provider,
    required this.localizer,
    required this.onBack,
  });

  final CountingGameProvider provider;
  final AppLocalizations localizer;

  /// The header's back button: back to the level list or the trail.
  final VoidCallback onBack;

  @override
  State<CountingGameView> createState() => _CountingGameViewState();
}

class _CountingGameViewState extends State<CountingGameView> {
  /// How far down the question panel the play area starts: half way down
  /// a one- or two-line panel, so its lower half overlaps the play area. A
  /// taller (three-line) panel overlaps further, and the play area's
  /// clear band grows to match.
  static const double _questionOverlapTop = CountingQuestionPanel.minHeight / 2;

  /// Extra inset each side of the question panel, making it 32px narrower
  /// than the play area.
  static const double _questionInset = 16;

  /// True during the pause after an answer tap, while the correct / wrong
  /// sound plays and every answer button is greyed out.
  bool _isWaiting = false;

  void _onAnswerTapped(int n) {
    if (_isWaiting) return;
    final provider = widget.provider;
    if (n == provider.correctAnswer) {
      HapticFeedback.mediumImpact();
      AudioService.playCorrect('counting_game');
      setState(() => _isWaiting = true);
      final delay = provider.isTimedLevel
          ? const Duration(milliseconds: 500)
          : provider.currentQuestionType == QuestionType.total
          ? const Duration(seconds: 1)
          : const Duration(milliseconds: 500);
      Future.delayed(delay, () {
        if (!mounted) return;
        setState(() => _isWaiting = false);
        provider.selectAnswer(n);
      });
    } else {
      HapticFeedback.mediumImpact();
      Future.delayed(const Duration(milliseconds: 150), () {
        if (mounted) HapticFeedback.mediumImpact();
      });
      AudioService.playWrong(
        'counting_game',
        sfx: provider.isRandomLevel
            ? 'counting_game/random-wrong.mp3'
            : 'counting_game/pattern-wrong.mp3',
      );
      setState(() => _isWaiting = true);
      final wrongDelay = provider.isTimedLevel
          ? const Duration(milliseconds: 500)
          : const Duration(seconds: 2);
      Future.delayed(wrongDelay, () {
        if (!mounted) return;
        setState(() => _isWaiting = false);
        provider.selectAnswer(n);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = widget.provider;
    final localizer = widget.localizer;

    return Column(
      children: [
        const SizedBox(height: 8),

        GameHeaderBar(
          onBack: widget.onBack,
          scoreValue: '${provider.score}',
          // Tab-relative number, matching what the child tapped on the
          // level select (Random tab shows levels 7-13 as 1-7).
          levelNumber: CountingGameProvider.displayLevelNumber(
            provider.levelNumber,
          ),
          centerContent: provider.isTimedLevel
              ? ValueListenableBuilder<int>(
                  valueListenable: provider.secondsLeft,
                  builder: (context, seconds, _) => GameTimerDisplay(
                    formattedTime: GameTimerDisplay.format(
                      Duration(seconds: seconds),
                    ),
                  ),
                )
              : Center(
                  child: Text(
                    '${localizer('counting_game.round_label')} ${provider.roundNumber} '
                    '${localizer('counting_game.of_label')} ${CountingGameProvider.totalRounds}',
                    style: const TextStyle(
                      fontFamily: 'Quicksand',
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
        ),

        const SizedBox(height: 12),

        // The question panel overlaps the top of the play area: the play
        // area starts halfway down the panel, and keeps that overlap clear
        // inside so no dots or pictures sit under the question.
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final question = CountingQuestionPanel(
                round: provider.currentRound,
                colours: provider.colours,
                questionType: provider.currentQuestionType,
                roundNumber: provider.roundNumber,
                localizer: localizer,
              );
              const questionSides = AppSizes.paddingLarge + _questionInset;
              final questionHeight = question.heightFor(
                context,
                constraints.maxWidth - 2 * questionSides,
              );
              return Stack(
                children: [
                  Positioned.fill(
                    top: _questionOverlapTop,
                    left: AppSizes.paddingLarge,
                    right: AppSizes.paddingLarge,
                    child: CountingPlayArea(
                      round: provider.currentRound,
                      roundNumber: provider.roundNumber,
                      colours: provider.colours,
                      topInset: questionHeight - _questionOverlapTop,
                    ),
                  ),
                  Positioned(
                    top: 0,
                    left: questionSides,
                    right: questionSides,
                    child: question,
                  ),
                ],
              );
            },
          ),
        ),

        const SizedBox(height: 16),

        // Try again message (visible when any wrong answer is disabled)
        AnimatedOpacity(
          opacity: provider.disabledAnswers.isNotEmpty ? 1.0 : 0.0,
          duration: const Duration(milliseconds: 200),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.refresh, color: AppColors.accentRed, size: 24),
              const SizedBox(width: AppSizes.spacingSmall),
              Text(
                localizer('general.try_again'),
                style: const TextStyle(
                  fontFamily: 'Quicksand',
                  fontSize: AppSizes.fontSizeLarge,
                  fontWeight: FontWeight.w600,
                  color: AppColors.accentRed,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSizes.paddingLarge,
          ),
          child: CountingAnswerRow(
            options: provider.answerOptions,
            disabledAnswers: _isWaiting
                ? provider.answerOptions.toSet()
                : provider.disabledAnswers,
            onTap: _onAnswerTapped,
            // Hidden for levels that opt out, and for every level while
            // Champion Mode is on (the player must read the BSL sign).
            showNumbers: provider.showAnswerNumerals,
          ),
        ),

        const SizedBox(height: AppSizes.spacingLarge),
      ],
    );
  }
}
