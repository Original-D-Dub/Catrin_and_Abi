import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../shared/services/audio_service.dart';
import '../../../shared/widgets/game_header_bar.dart';
import '../providers/number_race_provider.dart';
import 'bsl_answer_row.dart';
import 'race_question_box.dart';
import 'race_track_lanes.dart';

/// The race itself: header, question box, race track and BSL answer
/// buttons.
///
/// Owns the short pause after an answer tap. That pause only rebuilds this
/// view, not the screen's overlays, app bar or background. On timed levels
/// the clock in the header listens to [NumberRaceProvider.clockTick] on its
/// own, so its once-a-second tick rebuilds just the time text.
class RaceGameView extends StatefulWidget {
  const RaceGameView({
    super.key,
    required this.provider,
    required this.localizer,
  });

  final NumberRaceProvider provider;
  final AppLocalizations localizer;

  @override
  State<RaceGameView> createState() => _RaceGameViewState();
}

class _RaceGameViewState extends State<RaceGameView> {
  /// Screens narrower than this (phones) get compact spacing around the
  /// answer buttons, and square buttons on the levels without digits.
  static const double _compactMaxWidth = 600;

  /// True for the short pause after an answer tap, while the correct /
  /// wrong sound plays and the buttons are dimmed.
  bool _isWaiting = false;

  void _onAnswerTapped(int n) {
    if (_isWaiting) return;
    final provider = widget.provider;
    HapticFeedback.mediumImpact();
    if (n == provider.currentDotCount) {
      AudioService.playCorrect('number_race');
    } else {
      AudioService.playWrong('number_race');
    }
    setState(() => _isWaiting = true);
    Future.delayed(const Duration(milliseconds: 700), () {
      if (!mounted) return;
      provider.selectAnswer(n);
      setState(() => _isWaiting = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = widget.provider;
    final localizer = widget.localizer;
    // On phones the answer buttons get half the usual space around and
    // between them, and on the levels without digits (10-13) they are
    // large squares, so the signs aren't kept small by the narrow screen.
    // Tablets keep the standard buttons and spacing.
    final compact = MediaQuery.sizeOf(context).width < _compactMaxWidth;
    final square = compact && !provider.showAnswerDigits;
    // Tablets in landscape get a bigger question and taller answer buttons,
    // so the signs have more room.
    final size = MediaQuery.sizeOf(context);
    final tabletLandscape =
        size.shortestSide >= _compactMaxWidth && size.width > size.height;
    return Column(
      children: [
        const SizedBox(height: 8),

        GameHeaderBar(
          onBack: () => provider.showCharacterSelection(),
          scoreValue: '${provider.score}',
          levelNumber: provider.level,
          centerContent: provider.isTimedLevel
              ? ValueListenableBuilder<int>(
                  valueListenable: provider.clockTick,
                  builder: (context, _, _) => GameTimerDisplay(
                    formattedTime: GameTimerDisplay.format(
                      provider.elapsedTime,
                    ),
                  ),
                )
              : Center(
                  child: Text(
                    '${localizer('number_race.question_label')} ${provider.questionNumber} '
                    '${localizer('number_race.of_label')} ${provider.raceLength}',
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

        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSizes.paddingLarge,
          ),
          child: RaceQuestionBox(
            question: localizer('number_race.question'),
            count: provider.currentDotCount,
            textureIndex: provider.questionNumber,
            questionFontScale: tabletLandscape ? 1.5 : 1.0,
          ),
        ),

        const SizedBox(height: 12),

        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSizes.paddingLarge,
            ),
            child: RaceTrackLanes(
              progress: provider.progress,
              raceLength: provider.raceLength,
            ),
          ),
        ),

        SizedBox(height: compact ? 6 : 12),

        Padding(
          padding: EdgeInsets.symmetric(
            horizontal: compact
                ? AppSizes.paddingLarge / 2
                : AppSizes.paddingLarge,
          ),
          child: BslAnswerRow(
            options: provider.answerOptions,
            showDigits: provider.showAnswerDigits,
            square: square,
            compact: compact,
            extraSignHeight: tabletLandscape ? 32 : 0,
            enabled: !_isWaiting,
            onTap: _onAnswerTapped,
          ),
        ),

        SizedBox(
          height: compact ? AppSizes.spacingLarge / 2 : AppSizes.spacingLarge,
        ),
      ],
    );
  }
}
