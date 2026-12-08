import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/constants/game_filters.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../shared/services/audio_service.dart';
import '../../../shared/widgets/game_header_bar.dart';
import '../../../shared/widgets/instruction_bubble.dart';
import '../providers/letter_bingo_provider.dart';
import 'bingo_play_area.dart';

/// A single-player level being played: header, the called letter beside
/// the tile grid, and — on a first play — the "tap the first/second tile"
/// instruction bubble under the header.
///
/// Owns the "Try again" message after a wrong tap, so showing and hiding
/// it rebuilds only this view, not the screen or the BINGO celebration.
class BingoGameView extends StatefulWidget {
  const BingoGameView({
    super.key,
    required this.provider,
    required this.localizer,
    required this.onBack,
    required this.introFuture,
    required this.tapFirstAudio,
    required this.tapSecondAudio,
    required this.showTapInstructions,
    required this.onDismissTapInstructions,
    required this.onTapInstructionAudioComplete,
  });

  final LetterBingoProvider provider;
  final AppLocalizations localizer;
  final VoidCallback onBack;

  /// Completes when the level's spoken intro has finished.
  final Future<void>? introFuture;

  /// Complete when the tap_first / tap_second bubble's clip finishes.
  final Future<void> tapFirstAudio;
  final Future<void> tapSecondAudio;

  /// Whether the player still needs the tap instructions.
  final bool showTapInstructions;
  final VoidCallback onDismissTapInstructions;
  final ValueChanged<String> onTapInstructionAudioComplete;

  @override
  State<BingoGameView> createState() => _BingoGameViewState();
}

class _BingoGameViewState extends State<BingoGameView> {
  bool _showTryAgain = false;
  final _tapInstructionBubbleKey = GlobalKey<InstructionBubbleState>();

  /// GameHeaderBar's fixed height.
  static const double _headerHeight = 88;

  @override
  void initState() {
    super.initState();
    widget.provider.onWrongTap = _handleWrongTap;
  }

  @override
  void dispose() {
    if (widget.provider.onWrongTap == _handleWrongTap) {
      widget.provider.onWrongTap = null;
    }
    super.dispose();
  }

  void _handleWrongTap() {
    if (!mounted) return;
    setState(() => _showTryAgain = true);
    AudioService.playTryAgain(locale: widget.localizer.locale);
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) setState(() => _showTryAgain = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = widget.provider;
    final localizer = widget.localizer;
    final iac = provider.signSystem == SignSystem.iac;
    final showTapInstructions =
        provider.phase == LetterBingoPhase.playing &&
        widget.showTapInstructions;
    final tappingFirst = provider.tappedLetters.isEmpty;

    // Hold the first letter's sound until both the intro and the tap_first
    // bubble's clip have finished; hold the second letter's sound until the
    // tap_second bubble's clip has finished. Only relevant while the
    // instructions are actually showing — once dismissed, letters play as
    // soon as they're called.
    final firstLetterGate = showTapInstructions
        ? Future.wait([
            widget.introFuture ?? Future<void>.value(),
            widget.tapFirstAudio,
          ]).then((_) {})
        : widget.introFuture;
    final secondLetterGate = showTapInstructions ? widget.tapSecondAudio : null;

    return Stack(
      children: [
        Column(
          children: [
            const SizedBox(height: 8),
            GameHeaderBar(
              onBack: widget.onBack,
              showScore: false,
              levelNumber: provider.currentLevel?.number ?? 1,
              centerContent: Center(
                child: Text(
                  provider.currentLevel != null
                      ? localizer(provider.currentLevel!.name)
                      : '',
                  style: const TextStyle(
                    fontFamily: 'Quicksand',
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
            Expanded(
              child: BingoPlayArea(
                provider: provider,
                localizer: localizer,
                showTryAgain: _showTryAgain,
                firstLetterGate: firstLetterGate,
                secondLetterGate: secondLetterGate,
              ),
            ),
          ],
        ),

        if (showTapInstructions)
          Positioned.fill(
            child: Align(
              alignment: Alignment.topCenter,
              // 8px leading gap + the header's height + a small breathing
              // gap, so the bubble sits just below the header bar.
              child: Padding(
                padding: const EdgeInsets.only(
                  top: 8 + _headerHeight + AppSizes.spacingSmall,
                ),
                child: InstructionBubble(
                  key: _tapInstructionBubbleKey,
                  audioGameId: tappingFirst
                      ? (iac ? 'letter_bingo_iac' : 'letter_bingo_bsl')
                      : 'letter_bingo',
                  messageKey: tappingFirst ? 'tap_first' : 'tap_second',
                  text: tappingFirst
                      ? localizer(
                          iac
                              ? 'letter_bingo.iac.tap_first'
                              : 'letter_bingo.bsl.tap_first',
                        )
                      : localizer('letter_bingo.tap_second'),
                  locale: localizer.locale,
                  dismissLabel: localizer('letter_bingo.got_it'),
                  onDismiss: widget.onDismissTapInstructions,
                  onAudioComplete: widget.onTapInstructionAudioComplete,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
