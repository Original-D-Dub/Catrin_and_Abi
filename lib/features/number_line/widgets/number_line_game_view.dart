import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../shared/services/audio_service.dart';
import '../../../shared/widgets/game_header_bar.dart';
import '../providers/number_line_provider.dart';
import 'number_line_answer_button.dart';
import 'number_line_track.dart';
import '../../../shared/widgets/yarn_frame.dart';

/// The level being played: header, picture, the question with the number
/// line, and the two answer buttons.
///
/// Owns the answer animation: after a tap, cakes are added one by one (or,
/// on counting levels, counted along the line) with each number spoken,
/// then the feedback plays and the round moves on. Each step only rebuilds
/// this view, not the screen's background or success overlay.
class NumberLineGameView extends StatefulWidget {
  const NumberLineGameView({
    super.key,
    required this.provider,
    required this.localizer,
  });

  final NumberLineGameProvider provider;
  final AppLocalizations localizer;

  @override
  State<NumberLineGameView> createState() => _NumberLineGameViewState();
}

class _NumberLineGameViewState extends State<NumberLineGameView> {
  bool _isAnimating = false;

  /// How many counters have moved onto the number line so far this
  /// animation — or, on counting levels, how many positions have been
  /// counted along it.
  int _fillProgress = 0;

  /// The answer the player tapped (used to decide correct/wrong after anim).
  int? _animatingAnswer;

  String get _locale => widget.localizer.locale;

  // ── Answer handling ────────────────────────────────────────────────────────

  void _onAnswerTapped(int answer) {
    if (_isAnimating) return;
    final provider = widget.provider;

    // If wrong, mark it in the provider immediately so _triedWrong is set.
    if (answer != provider.correctAnswer) {
      provider.selectAnswer(answer);
    }

    setState(() {
      _isAnimating = true;
      _fillProgress = 0;
      _animatingAnswer = answer;
    });

    if (provider.currentLevel.countCakes) {
      _fillNextSlot(1, answer);
    } else {
      _countOnFrom(answer);
    }
  }

  /// Make-N levels: say how many cakes are already on the line, pause,
  /// then count on as the new cakes are added.
  Future<void> _countOnFrom(int answer) async {
    // Capped because completion events never fire on Android (SoundPool),
    // which would otherwise stall here for AudioService's 30 s timeout.
    await AudioService.playSpeechMp3(
      '${widget.provider.circleCount}',
      locale: _locale,
    ).timeout(const Duration(milliseconds: 1500), onTimeout: () {});
    if (!mounted) return;
    _fillNextSlot(1, answer, delay: const Duration(milliseconds: 600));
  }

  void _fillNextSlot(
    int next,
    int total, {
    Duration delay = const Duration(milliseconds: 900),
  }) {
    Future.delayed(delay, () {
      if (!mounted) return;
      final provider = widget.provider;
      setState(() => _fillProgress = next);

      // A cake is off the line when it would overflow past the target
      // number. Counting levels add no cakes — they count along the line.
      final isOffLine =
          !provider.currentLevel.countCakes &&
          provider.circleCount + next > provider.currentLevel.targetNumber;
      if (isOffLine) {
        // 1200 ms matches the off-line drop animation duration in
        // NumberLineTrack.
        Future.delayed(const Duration(milliseconds: 1200), () {
          if (!mounted) return;
          AudioService.playMp3('number_line/cake_drop.mp3').ignore();
        });
      } else {
        // Make-N levels count on from the cakes already on the line (e.g.
        // 2 cakes showing → "3, 4, 5…"); counting levels count from 1.
        final spoken = provider.currentLevel.countCakes
            ? next
            : provider.circleCount + next;
        // playSpeechMp3 adds the 'general_' prefix itself → general_<n>.mp3.
        AudioService.playSpeechMp3('$spoken', locale: _locale).ignore();
      }

      if (next < total) {
        _fillNextSlot(next + 1, total);
      } else {
        // All counters placed — wait then play feedback sound and advance.
        Future.delayed(const Duration(milliseconds: 600), () {
          if (!mounted) return;
          final answer = _animatingAnswer!;
          final correct = provider.correctAnswer;
          if (answer == correct) {
            // Levels 1 and 2 stay quiet on a correct answer.
            if (provider.levelNumber > 2) {
              AudioService.playCorrect('number_line_game');
            }
          } else if (answer > correct) {
            AudioService.speakWithMp3(
              '',
              mp3Path: 'general_oops.mp3',
              locale: _locale,
            ).ignore();
          } else {
            AudioService.speakWithMp3(
              '',
              mp3Path: 'number_line_we_need_more.mp3',
              locale: _locale,
            ).ignore();
          }

          Future.delayed(const Duration(milliseconds: 3000), () {
            if (!mounted) return;
            setState(() {
              _isAnimating = false;
              _fillProgress = 0;
              _animatingAnswer = null;
            });
            // Advance — selectAnswer handles scoring if not already wrong.
            provider.selectAnswer(provider.correctAnswer);
          });
        });
      }
    });
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final provider = widget.provider;
    final localizer = widget.localizer;
    final level = provider.currentLevel;

    return Column(
      children: [
        const SizedBox(height: 8),

        GameHeaderBar(
          onBack: () => provider.showLevelSelection(),
          scoreValue: '${provider.score}',
          levelNumber: provider.levelNumber,
          centerContent: Center(
            child: Text(
              '${localizer('number_line.round_label')} ${provider.roundNumber} '
              '${localizer('number_line.of_label')} ${level.totalRounds}',
              style: const TextStyle(
                fontFamily: 'Quicksand',
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ),

        const SizedBox(height: 16),

        const _HeaderPicture(),

        const SizedBox(height: 16),

        // Question + number line — all in one container
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSizes.paddingLarge,
          ),
          child: _StyledContainer(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  level.countCakes
                      ? localizer('number_line.question_count')
                      : localizer(
                          'number_line.question',
                        ).replaceAll('{n}', '${level.targetNumber}'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: 'Quicksand',
                    fontSize: AppSizes.fontSizeLarge,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: NumberLineTrack(
                    originalCount: provider.circleCount,
                    filledCount: level.countCakes ? 0 : _fillProgress,
                    countedCount: level.countCakes ? _fillProgress : 0,
                    divisions: level.targetNumber + 1,
                    roundKey: '${provider.levelNumber}_${provider.roundNumber}',
                  ),
                ),
                const SizedBox(height: 4),
              ],
            ),
          ),
        ),

        const SizedBox(height: 16),

        // Answer buttons — square, side by side, leaving the vertical space
        // the old portrait stack took for the bigger BSL symbols. Capped at
        // 260 so the squares stay reasonable on wide screens.
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSizes.paddingLarge,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < 2; i++) ...[
                if (i > 0) const SizedBox(width: AppSizes.spacingSmall),
                Flexible(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 260),
                    child: NumberLineAnswerButton(
                      n: provider.answerOptions[i],
                      disabled: _isAnimating,
                      showBslOnly: level.showBslOnly,
                      onTap: () => _onAnswerTapped(provider.answerOptions[i]),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: AppSizes.spacingLarge),
      ],
    );
  }
}

/// Header illustration — full width in portrait, but sized to the
/// available height (not the full width) in landscape so it doesn't push
/// the question/answers off screen. Const and in its own [RepaintBoundary],
/// so it's neither rebuilt nor repainted as the cakes animate.
class _HeaderPicture extends StatelessWidget {
  const _HeaderPicture();

  @override
  Widget build(BuildContext context) {
    final isLandscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    final image = RepaintBoundary(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: AspectRatio(
          aspectRatio: 503 / 345,
          child: Image.asset(
            'assets/images/make10_number_line/make10-screen.jpg',
            fit: BoxFit.cover,
          ),
        ),
      ),
    );
    if (isLandscape) {
      return Center(child: SizedBox(height: 110, child: image));
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.paddingLarge),
      child: image,
    );
  }
}

/// The white play-area frame (matches Bubble Pop's).
class _StyledContainer extends StatelessWidget {
  const _StyledContainer({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return YarnFrame(
      width: double.infinity,
      color: AppColors.accentWhite,
      borderRadius: 18,
      padding: const EdgeInsets.all(AppSizes.spacingMedium),
      child: child,
    );
  }
}
