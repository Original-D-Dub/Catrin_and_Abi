import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../shared/services/audio_service.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../shared/widgets/game_app_bar.dart';
import '../../../shared/widgets/game_success_overlay.dart';
import '../models/sudoku_models.dart';
import '../providers/sudoku_provider.dart';
import '../widgets/sudoku_game_view.dart';
import '../widgets/sudoku_level_select.dart';
import '../../../shared/widgets/logo_tile_background.dart';

class SudokuScreen extends StatelessWidget {
  final String locale;

  const SudokuScreen({super.key, this.locale = 'en'});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => SudokuProvider(),
      child: _SudokuBody(locale: locale),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────

class _SudokuBody extends StatefulWidget {
  final String locale;

  const _SudokuBody({required this.locale});

  @override
  State<_SudokuBody> createState() => _SudokuBodyState();
}

class _SudokuBodyState extends State<_SudokuBody> {
  bool _showSuccess = false;
  Timer? _successTimer;
  SudokuProvider? _trackedProvider;
  String _lastTutorialMessageKey = '';

  @override
  void initState() {
    super.initState();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final provider = context.read<SudokuProvider>();
    if (_trackedProvider != provider) {
      _trackedProvider?.removeListener(_onProviderChanged);
      _trackedProvider = provider;
      provider.addListener(_onProviderChanged);
    }
  }

  void _onProviderChanged() {
    final provider = _trackedProvider;
    if (provider == null) return;
    if (provider.isComplete && _successTimer == null && !_showSuccess) {
      _successTimer = Timer(const Duration(seconds: 6), () {
        if (mounted) setState(() => _showSuccess = true);
        _successTimer = null;
      });
    } else if (!provider.isComplete) {
      _successTimer?.cancel();
      _successTimer = null;
      if (_showSuccess) setState(() => _showSuccess = false);
    }

    // Play audio when the tutorial message changes.
    if (provider.difficulty == SudokuDifficulty.howToPlay) {
      final key = provider.tutorialMessageKey;
      if (key != _lastTutorialMessageKey) {
        _lastTutorialMessageKey = key;
        final path = _audioPathForTutorialKey(key);
        if (path != null) AudioService.playMp3(path).ignore();
      }
    } else {
      _lastTutorialMessageKey = '';
    }
  }

  static String? _audioPathForTutorialKey(String key) => switch (key) {
    'sudoku.howtoplay.step0'            => 'sudoku/howtoplay.step0.mp3',
    'sudoku.howtoplay.step1'            => 'sudoku/howtoplay.step1.mp3',
    'sudoku.howtoplay.step2'            => 'sudoku/howtoplay.step2.mp3',
    'sudoku.howtoplay.step3'            => 'sudoku/howtoplay.step3.mp3',
    'sudoku.howtoplay.step4'            => 'sudoku/howtoplay.step4.mp3',
    'sudoku.howtoplay.step5'            => 'sudoku/howtoplay.step5.mp3',
    'sudoku.howtoplay.error'            => 'sudoku/howtoplay.error.mp3',
    'sudoku.howtoplay.hint.tap_bsl'     => 'sudoku/howtoplay.tap_bsl.mp3',
    'sudoku.howtoplay.hint.tap_keyboard'=> 'sudoku/howtoplay.tap_keyboard.mp3',
    _                                   => null,
  };

  @override
  void dispose() {
    _successTimer?.cancel();
    _trackedProvider?.removeListener(_onProviderChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final localizer = AppLocalizations(locale: widget.locale);
    return Consumer<SudokuProvider>(
      builder: (context, provider, _) {
        return Scaffold(
          extendBodyBehindAppBar: true,
          appBar: provider.showLevelSelect
              ? GameAppBar(
                  title: localizer('sudoku.title'),
                  onBack: () => Navigator.of(context).pop(),
                )
              : null,
          body: Stack(
            children: [
              // ── Background ───────────────────────────────────────────────
              // Own layer, so nothing drawn over it (e.g. the tutorial's
              // pulsing key) makes the tiled background repaint.
              const Positioned.fill(
                child: RepaintBoundary(
                  child: DecoratedBox(decoration: LogoTileDecoration()),
                ),
              ),

              // ── All content sits inside SafeArea ─────────────────────────
              SafeArea(
                child: provider.showLevelSelect
                    ? SudokuLevelSelect(provider: provider, localizer: localizer)
                    : SudokuGameView(provider: provider, localizer: localizer),
              ),

              // ── Success overlay (8-second delay via _showSuccess) ────────
              if (!provider.showLevelSelect && _showSuccess)
                Positioned.fill(
                  child: GameSuccessOverlay(
                    gameId: 'sudoku',
                    scoreStyle: SuccessScoreStyle.custom,
                    customScoreLine: localizer('sudoku.puzzle_solved'),
                    showPersonalBest: false,
                    locale: widget.locale,
                    onPlayAgain: () {
                      _successTimer?.cancel();
                      _successTimer = null;
                      provider.nextPuzzle();
                    },
                    onChangeLevel: () {
                      _successTimer?.cancel();
                      _successTimer = null;
                      provider.showLevelSelection();
                    },
                  ),
                ),

            ],
          ),
        );
      },
    );
  }
}
