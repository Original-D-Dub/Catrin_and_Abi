import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../shared/services/audio_service.dart';
import '../../../shared/widgets/game_app_bar.dart';
import '../../../shared/widgets/game_success_overlay.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../shared/widgets/level_select_screen.dart';
import '../providers/number_line_provider.dart';
import '../widgets/number_line_game_view.dart';
import '../../../shared/widgets/logo_tile_background.dart';

class NumberLineGameScreen extends StatefulWidget {
  final String locale;

  const NumberLineGameScreen({super.key, this.locale = 'en'});

  @override
  State<NumberLineGameScreen> createState() => _NumberLineGameScreenState();
}

class _NumberLineGameScreenState extends State<NumberLineGameScreen> {
  NumberLineGameProvider? _provider;
  int _lastAudioRound = -1;
  int _lastAudioLevel = -1;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final provider = context.read<NumberLineGameProvider>();
    if (_provider != provider) {
      _provider?.removeListener(_onProviderChanged);
      _provider = provider;
      _provider!.addListener(_onProviderChanged);
    }
  }

  @override
  void dispose() {
    _provider?.removeListener(_onProviderChanged);
    super.dispose();
  }

  void _onProviderChanged() {
    final provider = _provider;
    if (provider == null) return;
    if (provider.showLevelSelect) return;
    if (provider.state == NumberLineGameState.won) return;
    if (provider.roundNumber == _lastAudioRound &&
        provider.levelNumber == _lastAudioLevel) {
      return;
    }

    _lastAudioRound = provider.roundNumber;
    _lastAudioLevel = provider.levelNumber;
    _playQuestionAudio(provider.currentLevel);
  }

  Future<void> _playQuestionAudio(NumberLineLevel level) async {
    if (level.countCakes) {
      await AudioService.speakWithMp3(
        '',
        mp3Path: 'number_line_how_many_cakes_do_you_see.mp3',
        locale: widget.locale,
      );
      return;
    }
    final numberFile = 'general_${level.targetNumber}.mp3';
    await AudioService.speakSequentialMp3s(
      'number_line_how_many_cakes_do_we_need_to_make.mp3',
      numberFile,
      leadMs: 240,
      locale: widget.locale,
    );
  }

  // ── Build ────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final localizer = AppLocalizations(locale: widget.locale);
    return Consumer<NumberLineGameProvider>(
      builder: (context, provider, _) {
        return Scaffold(
          extendBodyBehindAppBar: true,
          appBar: provider.showLevelSelect
              ? GameAppBar(
                  title: localizer('number_line.title'),
                  onBack: () => Navigator.of(context).pop(),
                )
              : null,
          body: Container(
            decoration: const LogoTileDecoration(),
            child: Stack(
              children: [
                SafeArea(
                  child: provider.showLevelSelect
                      ? _buildLevelSelect(context, provider, localizer)
                      : NumberLineGameView(
                          provider: provider,
                          localizer: localizer,
                        ),
                ),
                if (!provider.showLevelSelect &&
                    provider.state == NumberLineGameState.won)
                  Positioned.fill(
                    child: GameSuccessOverlay(
                      gameId: 'number_line_game',
                      locale: widget.locale,
                      trophyAnimation: true,
                      preSuccessSfx: 'number_line/make10-complete.mp3',
                      preSuccessSfxTimeout:
                          const Duration(milliseconds: 4500),
                      scoreStyle: SuccessScoreStyle.youScored,
                      score: provider.score,
                      showPersonalBest: true,
                      isNewPersonalBest:
                          provider.lastResult?.isNewPersonalBest ?? false,
                      personalBest: provider.lastResult?.personalBest,
                      onPlayAgain: () =>
                          provider.startGame(provider.levelNumber - 1),
                      onNextLevel:
                          provider.levelNumber < numberLineLevels.length
                              ? () => provider.startGame(provider.levelNumber)
                              : null,
                      onChangeLevel: () => provider.showLevelSelection(),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ── Level select ─────────────────────────────────────────────────────────────

  Widget _buildLevelSelect(
      BuildContext context, NumberLineGameProvider provider, AppLocalizations localizer) {
    return LevelSelectScreen(
      subtitle: localizer('number_line.subtitle'),
      locale: localizer.locale,
      levels: List.generate(numberLineLevels.length, (i) {
        final level = numberLineLevels[i];
        return LevelSelectItem(
          number: level.number,
          name: localizer(level.name),
          color: levelColor(i),
          onTap: () {
            provider.startGame(i);
            //AudioService.playIntro('number_line_game'); //commented out  because instructions are duplicated in game. safe to remove
          },
        );
      }),
    );
  }
}
