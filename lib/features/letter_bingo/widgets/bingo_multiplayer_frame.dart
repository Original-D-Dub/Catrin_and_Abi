import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/game_header_bar.dart';

/// Header bar (back arrow + [title]) above [child], for the multiplayer
/// Caller and Player screens. With [scoreValue] set, the header's score box
/// shows it under [scoreLabel].
class BingoMultiplayerFrame extends StatelessWidget {
  const BingoMultiplayerFrame({
    super.key,
    required this.title,
    required this.onBack,
    required this.child,
    this.scoreLabel,
    this.scoreValue,
  });

  final String title;
  final VoidCallback onBack;
  final Widget child;
  final String? scoreLabel;
  final int? scoreValue;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 8),
        GameHeaderBar(
          onBack: onBack,
          showScore: scoreValue != null,
          scoreLabel: scoreLabel ?? '',
          scoreValue: '${scoreValue ?? 0}',
          showLevel: false,
          levelNumber: 1,
          centerContent: Center(
            child: Text(
              title,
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
        Expanded(child: child),
      ],
    );
  }
}
