import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../bsl_maths/widgets/bsl_number_display.dart';
import '../providers/sudoku_provider.dart';

/// The number picker under the grid: one BSL-sign key per number, laid out
/// box-width across (e.g. 3 × 3 for a 9 × 9 puzzle).
class SudokuNumberPicker extends StatelessWidget {
  final SudokuProvider provider;
  final double cellSize;

  const SudokuNumberPicker({
    super.key,
    required this.provider,
    required this.cellSize,
  });

  static const double _spacing = 8.0;

  @override
  Widget build(BuildContext context) {
    final cols = math.max(provider.boxWidth, provider.boxHeight);
    final rows = provider.gridSize ~/ cols;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(rows, (row) {
        return Padding(
          padding: EdgeInsets.only(bottom: row < rows - 1 ? _spacing : 0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(cols, (col) {
              final n = row * cols + col + 1;
              return Padding(
                padding: EdgeInsets.only(right: col < cols - 1 ? _spacing : 0),
                child: _NumberKey(
                  number: n,
                  size: cellSize,
                  isSelected: provider.selectedNumber == n,
                  isPulsing: provider.tutorialTargetNumber == n,
                  onTap: () => provider.selectNumber(n),
                ),
              );
            }),
          ),
        );
      }),
    );
  }
}

/// One picker key. In the How to Play tutorial, the key the player should
/// tap starts pulsing amber after 6 seconds.
///
/// The pulse runs every frame, so each key sits in its own
/// [RepaintBoundary] and the sign is built once, outside the animation:
/// each frame then only repaints the key's background, not the sign, the
/// grid or the logo background behind the whole screen.
class _NumberKey extends StatefulWidget {
  final int number;
  final double size;
  final bool isSelected;
  final bool isPulsing;
  final VoidCallback onTap;

  const _NumberKey({
    required this.number,
    required this.size,
    required this.isSelected,
    this.isPulsing = false,
    required this.onTap,
  });

  @override
  State<_NumberKey> createState() => _NumberKeyState();
}

class _NumberKeyState extends State<_NumberKey>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;
  late final Animation<Color?> _color;
  Timer? _delayTimer;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _color = ColorTween(
      begin: Colors.amber.shade300,
      end: Colors.amber.shade50,
    ).animate(CurvedAnimation(parent: _pulse, curve: Curves.easeInOut));
    if (widget.isPulsing) _schedulePulse();
  }

  void _schedulePulse() {
    _delayTimer?.cancel();
    _delayTimer = Timer(const Duration(seconds: 6), () {
      if (mounted) _pulse.repeat(reverse: true);
    });
  }

  @override
  void didUpdateWidget(_NumberKey old) {
    super.didUpdateWidget(old);
    if (widget.isPulsing == old.isPulsing) return;
    if (widget.isPulsing) {
      _schedulePulse();
    } else {
      _delayTimer?.cancel();
      _pulse.stop();
      _pulse.reset();
    }
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _color,
          // Built once; only the background colour changes as it pulses.
          child: Center(
            child: BslNumberDisplay(
              number: widget.number,
              size: widget.size * 0.72,
            ),
          ),
          builder: (context, sign) {
            final Color bg;
            if (widget.isSelected) {
              bg = Colors.amber.shade300;
            } else if (widget.isPulsing) {
              bg = _color.value ?? Colors.amber.shade300;
            } else {
              bg = Colors.white.withValues(alpha: 0.88);
            }
            return Container(
              width: widget.size,
              height: widget.size,
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: widget.isSelected
                      ? Colors.amber.shade700
                      : AppColors.catrinBlue,
                  width: widget.isSelected ? 2.5 : 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.18),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: sign,
            );
          },
        ),
      ),
    );
  }
}
