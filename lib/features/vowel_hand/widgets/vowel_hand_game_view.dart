import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../shared/services/audio_service.dart';
import '../../../shared/widgets/game_header_bar.dart';
import '../providers/vowel_hand_provider.dart';
import 'bonus_pot.dart';
import 'vowel_hand_play_area.dart';
import 'vowel_top_letter_slot.dart';

/// The level being played: header, the letter/word slot, and the play
/// area, with bonus words floating down into the pot over the top.
///
/// Owns the "Try again" message and the bonus-word flights, so showing,
/// hiding or landing one rebuilds only this view — not the screen's
/// background, intro or success overlay. The countdown is read from
/// [VowelHandProvider.secondsLeft] by the timer display alone.
class VowelHandGameView extends StatefulWidget {
  const VowelHandGameView({
    super.key,
    required this.provider,
    required this.localizer,
    required this.onBack,
  });

  final VowelHandProvider provider;
  final AppLocalizations localizer;

  /// The header's back button.
  final VoidCallback onBack;

  @override
  State<VowelHandGameView> createState() => _VowelHandGameViewState();
}

class _VowelHandGameViewState extends State<VowelHandGameView> {
  /// Whether the "Try again" message is showing after a wrong tap.
  bool _showTryAgain = false;

  /// Hides [_showTryAgain] a few seconds after the latest wrong tap.
  Timer? _tryAgainTimer;

  /// Keys for floating a bonus word from the word slot down into the pot:
  /// the Stack the flights are drawn in, the word slot, and the pot.
  final GlobalKey _playStackKey = GlobalKey();
  final GlobalKey _wordSlotKey = GlobalKey();
  final GlobalKey _potKey = GlobalKey();

  /// Bonus words currently floating into the pot.
  final List<_BonusFlightData> _bonusFlights = [];
  int _nextBonusFlightId = 0;

  VowelHandProvider get _provider => widget.provider;

  @override
  void initState() {
    super.initState();
    _provider.onTryAgain = _handleTryAgain;
    _provider.onBonusWord = _handleBonusWord;
  }

  @override
  void dispose() {
    _tryAgainTimer?.cancel();
    if (_provider.onTryAgain == _handleTryAgain) _provider.onTryAgain = null;
    if (_provider.onBonusWord == _handleBonusWord) {
      _provider.onBonusWord = null;
    }
    super.dispose();
  }

  /// Shows "Try again" (in the UI language) with its matching audio after
  /// a wrong tap. Further wrong taps while it is showing keep it up for
  /// longer but don't restart the audio over itself.
  void _handleTryAgain() {
    if (!mounted) return;
    if (!_showTryAgain) {
      AudioService.playTryAgain(locale: widget.localizer.locale);
      setState(() => _showTryAgain = true);
    }
    _tryAgainTimer?.cancel();
    _tryAgainTimer = Timer(const Duration(milliseconds: 2500), () {
      if (mounted) setState(() => _showTryAgain = false);
    });
  }

  /// Floats [word] from the word slot down into the bonus pot and says it.
  /// The pot's number goes up when the word lands (see [_potCount]).
  void _handleBonusWord(String word) {
    if (!mounted) return;
    final stackBox =
        _playStackKey.currentContext?.findRenderObject() as RenderBox?;
    final wordBox =
        _wordSlotKey.currentContext?.findRenderObject() as RenderBox?;
    final potBox = _potKey.currentContext?.findRenderObject() as RenderBox?;
    // The first bonus of a game: drop any flight left over from an earlier
    // game (e.g. one cut short by leaving the level), so it can't hold the
    // pot's count down.
    if (_provider.bonusScore == 1) _bonusFlights.clear();
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) AudioService.speak(word);
    });
    if (stackBox == null || wordBox == null || potBox == null) {
      // Can't place the flight — just update the pot straight away.
      setState(() {});
      return;
    }
    Offset centreOf(RenderBox box) =>
        stackBox.globalToLocal(box.localToGlobal(box.size.center(Offset.zero)));
    setState(() {
      _bonusFlights.add(
        _BonusFlightData(
          id: _nextBonusFlightId++,
          word: word,
          from: centreOf(wordBox),
          // Aim for the pot's opening, just below its rim.
          to: centreOf(potBox) - Offset(0, BonusPot.height * 0.3),
        ),
      );
    });
  }

  /// The number on the bonus pot: bonus words that have landed, so each
  /// one only counts once it has floated down into the pot.
  int get _potCount => math.max(0, _provider.bonusScore - _bonusFlights.length);

  @override
  Widget build(BuildContext context) {
    final provider = _provider;
    return Stack(
      key: _playStackKey,
      children: [
        Column(
          children: [
            const SizedBox(height: 8),
            GameHeaderBar(
              onBack: widget.onBack,
              scoreValue: '${provider.score}',
              levelNumber: provider.displayNumberOf(provider.selectedLevel),
              centerContent: _headerCentre(provider),
            ),
            const SizedBox(height: 8),
            KeyedSubtree(
              key: _wordSlotKey,
              child: VowelTopLetterSlot(provider: provider),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: VowelHandPlayArea(
                provider: provider,
                localizer: widget.localizer,
                potKey: _potKey,
                potCount: _potCount,
                showTryAgain: _showTryAgain,
              ),
            ),
            const SizedBox(height: AppSizes.spacingLarge),
          ],
        ),

        // Bonus words floating down into the pot.
        for (final flight in _bonusFlights)
          BonusWordFlight(
            key: ValueKey(flight.id),
            word: flight.word,
            from: flight.from,
            to: flight.to,
            onLanded: () => setState(() => _bonusFlights.remove(flight)),
          ),
      ],
    );
  }

  /// The header's middle: letters done (untimed toddler levels), words
  /// done (word-count levels), or the countdown — which rebuilds on its
  /// own each second.
  Widget _headerCentre(VowelHandProvider provider) {
    const style = TextStyle(
      fontFamily: 'Quicksand',
      fontSize: 16,
      fontWeight: FontWeight.w600,
      color: Colors.white,
    );
    if (provider.selectedLevel.isToddler) {
      return Center(
        child: Text(
          '${provider.score} / ${provider.totalRounds}',
          style: style,
        ),
      );
    }
    if (provider.selectedLevel.isMultiVowel) {
      return Center(
        child: Text(
          '${provider.completedWords.length} / ${VowelHandProvider.targetWords} '
          '${widget.localizer.translate('vowel_hand.words_label')}',
          style: style,
        ),
      );
    }
    return ValueListenableBuilder<int>(
      valueListenable: provider.secondsLeft,
      // MM:SS, as this game has always shown it.
      builder: (context, _, _) =>
          GameTimerDisplay(formattedTime: provider.formattedTime),
    );
  }
}

/// One bonus word floating into the pot, positioned in the play Stack.
class _BonusFlightData {
  final int id;
  final String word;
  final Offset from;
  final Offset to;

  const _BonusFlightData({
    required this.id,
    required this.word,
    required this.from,
    required this.to,
  });
}
