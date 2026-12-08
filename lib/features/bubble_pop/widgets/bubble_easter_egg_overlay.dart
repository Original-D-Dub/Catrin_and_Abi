import 'package:material_ui/material_ui.dart';

/// The "🐱 Meow!" / "🐕 Woof!" pop-up shown when the player spells "cat"
/// or "dog" by popping bubbles. Doesn't block taps.
class BubbleEasterEggOverlay extends StatelessWidget {
  const BubbleEasterEggOverlay({super.key, required this.animal});

  /// 'cat' or 'dog'.
  final String animal;

  @override
  Widget build(BuildContext context) {
    final isCat = animal == 'cat';
    return IgnorePointer(
      child: Center(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.5, end: 1.5),
          duration: const Duration(milliseconds: 300),
          builder: (context, scale, child) {
            return Transform.scale(scale: scale, child: child);
          },
          child: Text(
            isCat ? '🐱 Meow!' : '🐕 Woof!',
            style: const TextStyle(
              fontFamily: 'Quicksand',
              fontSize: 60,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
