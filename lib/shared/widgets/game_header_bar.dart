import 'package:material_ui/material_ui.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/constants/app_colors.dart';
import '../services/audio_service.dart';
import 'back_arrow_icon.dart';
import 'button.dart';

/// In-game header bar: back arrow (inside rectangle, far left), score circle
/// (overlapping the rectangle just after the arrow), optional centre content,
/// and level number (right).
///
/// ```
/// ┌──────────────────────────────────────────────┐
/// │ ←  (Score)  │  centerContent or spacer  │ Lv │
/// └──────────────────────────────────────────────┘
///      ↑ circle overlaps rectangle vertically
/// ```
///
/// Pass [centerContent] as a widget that fills the centre expanded section.
/// Leave it null to show an empty spacer. Use [GameTimerDisplay] for the
/// standard timer pill shown in timed games.
class GameHeaderBar extends StatelessWidget {
  /// Called when the back arrow is tapped.
  final VoidCallback onBack;

  /// Label above the value in the score circle (e.g. "Score", "Matches").
  final String scoreLabel;

  /// Value displayed in the score circle (e.g. "5", "2/4").
  final String scoreValue;

  /// Font size for [scoreLabel]. Defaults to 16.
  final double scoreLabelFontSize;

  /// Font size for [scoreValue]. Defaults to 44.
  final double scoreValueFontSize;

  /// Level number shown on the right side of the bar.
  final int levelNumber;

  /// Widget shown in the centre expanded section. Null shows a spacer.
  final Widget? centerContent;

  /// When false the score circle is hidden and its row space is removed.
  final bool showScore;

  /// When false the level column on the right is hidden.
  final bool showLevel;

  /// Shown under [scoreLabel] in place of the [scoreValue] text, e.g. an
  /// animated counter. Scaled down if too wide for the score box.
  final Widget? scoreChild;

  const GameHeaderBar({
    super.key,
    required this.onBack,
    this.scoreLabel = '',
    this.scoreValue = '',
    this.scoreLabelFontSize = 16,
    this.scoreValueFontSize = 44,
    this.levelNumber = 0,
    this.centerContent,
    this.showScore = true,
    this.showLevel = true,
    this.scoreChild,
  });

  // Back arrow icon size, and the width reserved for it at the left of the
  // bar (icon plus 11px either side). Both double on devices wider than
  // [_wideScreenBreakpoint].
  static const double _arrowIconSize = 26;
  static const double _arrowWidth = 48;
  static const double _wideScreenBreakpoint = 600;
  // Total height of the header, and the bar's inset from its top and bottom
  // (the score box fills the full height plus some overhang).
  static const double _headerHeight = 88;
  static const double _barInset = 8;
  // Padding either side of the whole header.
  static const double _horizontalPadding = 16;
  // How far the score box tucks back under the arrow's reserved width.
  static const double _scoreArrowOverlap = 4;
  // Width reserved in the bar for the score box at its minimum width; the
  // centre content starts this far after the arrow, plus however much the
  // box has grown beyond [_scoreBoxSize].
  static const double _scoreRowReservation = 52;
  // Score box height, and its minimum width (grows to fit wide scores).
  static const double _scoreBoxSize = 104;
  // Corner radius: fully rounded — a circle at minimum width, a pill when
  // the box widens for long scores.
  static const double _scoreBoxRadius = _scoreBoxSize / 2;
  // Clearance for the stitching on each side of the score text, plus
  // horizontal breathing room around the text inside the box.
  static const double _stitchClearance = 4;
  static const double _scoreTextPadding = 14;
  // Horizontal padding around [scoreChild] inside the score box.
  static const double _scoreChildPadding = 6;
  // Corner radius of the header rectangle.
  static const double _barRadius = 18;
  // Gap between the level number and the bar's right edge, and between the
  // level label and number.
  static const double _levelRightPadding = 16;
  static const double _levelGap = 4;

  /// 45° drop shadow (equal x/y offset, down-right) that lifts the score
  /// box off the bar behind it.
  static const _scoreShadow = BoxShadow(
    color: Color(0x59000000),
    blurRadius: 6,
    offset: Offset(4, 4),
  );

  /// Base style for all header text: Quicksand semi-bold in white.
  static const _textStyle = TextStyle(
    fontFamily: 'Quicksand',
    fontWeight: FontWeight.w600,
    color: Colors.white,
  );
  static const _levelLabelStyle = TextStyle(
    fontFamily: 'Quicksand',
    fontWeight: FontWeight.w600,
    color: Colors.white,
    fontSize: 14,
    height: 1.0,
  );
  static const _levelValueStyle = TextStyle(
    fontFamily: 'Quicksand',
    fontWeight: FontWeight.w600,
    color: Colors.white,
    fontSize: 28,
    height: 1.0,
  );

  /// Felt gradient shared by the bar and the score box: the header colour
  /// with a lighter top edge and darker bottom edge, like the buttons.
  static const _fill = ButtonFill(
    AppColors.headerBackgroundLight,
    AppColors.headerBackground,
    AppColors.headerGradEnd,
  );

  /// Felt backdrop (gradient, fuzz texture, button stitching) for the bar
  /// and the score box, with [child] on top.
  static Widget _felt({required double radius, Widget? child}) {
    return FeltPanel(
      gradient: _fill.gradient,
      stitchColour: AppColors.headerBorderDark,
      radius: radius,
      child: child,
    );
  }

  /// Contents of the score box: [label] above [scoreValue] or [scoreChild].
  /// At least [_scoreBoxSize] square; widens to fit the text, so layout
  /// sizes the box without any manual text measuring. The height is fixed,
  /// so text too tall for it (large system text sizes) is scaled down to
  /// fit rather than overflowing.
  ///
  /// Marked as a live region so screen readers announce score changes.
  Widget _scoreContent(String label) {
    const textPadding = EdgeInsets.symmetric(
      horizontal: _stitchClearance + _scoreTextPadding,
    );
    final labelText = Text(
      label,
      style: _textStyle.copyWith(fontSize: scoreLabelFontSize),
    );
    final Widget content;
    if (scoreChild == null) {
      content = Semantics(
        liveRegion: true,
        label: '$label $scoreValue',
        excludeSemantics: true,
        // Scales the whole block down, keeping its proportions, if it is
        // taller than the box; the box narrows to match.
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Padding(
            padding: textPadding,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                labelText,
                Text(
                  scoreValue,
                  style: _textStyle.copyWith(
                    fontSize: scoreValueFontSize,
                    height: 1.0,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    } else {
      // [scoreChild] (often animated) must not widen the box — it is scaled
      // down instead — so a hidden copy of the label alone sets the width,
      // and the visible contents are laid over the whole box.
      content = Semantics(
        container: true,
        liveRegion: true,
        child: MergeSemantics(
          child: Stack(
            alignment: Alignment.center,
            children: [
              Padding(
                padding: textPadding,
                child: Visibility.maintain(visible: false, child: labelText),
              ),
              Positioned.fill(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    labelText,
                    // Gets whatever height the label leaves, so a tall
                    // [scoreChild] shrinks to fit instead of overflowing.
                    Flexible(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: _scoreChildPadding,
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: scoreChild,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }
    return ConstrainedBox(
      constraints: const BoxConstraints(
        minWidth: _scoreBoxSize,
        minHeight: _scoreBoxSize,
      ),
      child: content,
    );
  }

  void _handleBack() {
    AudioService.stopAll();
    onBack();
  }

  @override
  Widget build(BuildContext context) {
    final localizer = AppLocalizations.of(context);
    final scoreLabelText = scoreLabel.isEmpty
        ? localizer('general.score')
        : scoreLabel;
    final arrowScale = MediaQuery.sizeOf(context).width > _wideScreenBreakpoint
        ? 2.0
        : 1.0;
    final arrowIconSize = _arrowIconSize * arrowScale;
    final arrowWidth = _arrowWidth + _arrowIconSize * (arrowScale - 1);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: _horizontalPadding),
      // Cached as its own layer so animations in the game area below don't
      // repaint the felt, stitching and shadow; it repaints only when the
      // score, timer or level changes.
      child: RepaintBoundary(
        child: SizedBox(
          height: _headerHeight,
          child: CustomMultiChildLayout(
            delegate: _HeaderLayoutDelegate(arrowWidth: arrowWidth),
            children: [
              // Purple header rectangle — full width
              LayoutId(
                id: _HeaderSlot.bar,
                child: _felt(radius: _barRadius),
              ),

              // Back arrow
              LayoutId(
                id: _HeaderSlot.arrow,
                child: Semantics(
                  button: true,
                  label: localizer('general.back'),
                  excludeSemantics: true,
                  onTap: _handleBack,
                  child: GestureDetector(
                    onTap: _handleBack,
                    child: Center(child: BackArrowIcon(size: arrowIconSize)),
                  ),
                ),
              ),

              // Centre content, between the score box and the level
              if (centerContent != null)
                LayoutId(id: _HeaderSlot.centre, child: centerContent!),

              // Level number (right): label and number as one tight block,
              // read as one phrase ("Level 3"), centred vertically in the
              // bar and scaled down if large text makes it too tall.
              if (showLevel)
                LayoutId(
                  id: _HeaderSlot.level,
                  child: MergeSemantics(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            localizer('level_select.level_prefix'),
                            style: _levelLabelStyle,
                          ),
                          const SizedBox(height: _levelGap),
                          Text('$levelNumber', style: _levelValueStyle),
                        ],
                      ),
                    ),
                  ),
                ),

              // Score box — after the arrow, overlapping the bar vertically
              // (104 px box vs 72 px bar). Painted last so it sits on top.
              if (showScore)
                LayoutId(
                  id: _HeaderSlot.score,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(_scoreBoxRadius),
                      boxShadow: const [_scoreShadow],
                    ),
                    child: _felt(
                      radius: _scoreBoxRadius,
                      child: _scoreContent(scoreLabelText),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

enum _HeaderSlot { bar, arrow, score, centre, level }

/// Positions the [GameHeaderBar] pieces. The score box is laid out first at
/// its natural width, so the centre content can start after it however wide
/// a long score has made it.
class _HeaderLayoutDelegate extends MultiChildLayoutDelegate {
  _HeaderLayoutDelegate({required this.arrowWidth});

  final double arrowWidth;

  @override
  void performLayout(Size size) {
    const inset = GameHeaderBar._barInset;
    const boxSize = GameHeaderBar._scoreBoxSize;
    final barHeight = size.height - 2 * inset;

    layoutChild(
      _HeaderSlot.bar,
      BoxConstraints.tight(Size(size.width, barHeight)),
    );
    positionChild(_HeaderSlot.bar, const Offset(0, inset));

    layoutChild(
      _HeaderSlot.arrow,
      BoxConstraints.tight(Size(arrowWidth, barHeight)),
    );
    positionChild(_HeaderSlot.arrow, const Offset(0, inset));

    var centreLeft = arrowWidth;
    if (hasChild(_HeaderSlot.score)) {
      final scoreSize = layoutChild(
        _HeaderSlot.score,
        BoxConstraints(
          minWidth: boxSize,
          maxWidth: size.width,
          minHeight: boxSize,
          maxHeight: boxSize,
        ),
      );
      positionChild(
        _HeaderSlot.score,
        Offset(
          arrowWidth - GameHeaderBar._scoreArrowOverlap,
          (size.height - scoreSize.height) / 2,
        ),
      );
      centreLeft +=
          GameHeaderBar._scoreRowReservation + (scoreSize.width - boxSize);
    }

    var centreRight = size.width;
    if (hasChild(_HeaderSlot.level)) {
      final levelSize = layoutChild(
        _HeaderSlot.level,
        BoxConstraints(maxWidth: size.width, maxHeight: barHeight),
      );
      centreRight -= levelSize.width + GameHeaderBar._levelRightPadding;
      positionChild(
        _HeaderSlot.level,
        Offset(centreRight, inset + (barHeight - levelSize.height) / 2),
      );
    }

    if (hasChild(_HeaderSlot.centre)) {
      final width = (centreRight - centreLeft).clamp(0.0, size.width);
      final centreSize = layoutChild(
        _HeaderSlot.centre,
        BoxConstraints(minWidth: width, maxWidth: width, maxHeight: barHeight),
      );
      positionChild(
        _HeaderSlot.centre,
        Offset(centreLeft, inset + (barHeight - centreSize.height) / 2),
      );
    }
  }

  @override
  bool shouldRelayout(_HeaderLayoutDelegate oldDelegate) =>
      oldDelegate.arrowWidth != arrowWidth;
}

/// Timer pill widget for use as [GameHeaderBar.centerContent] in timed games.
///
/// Shows a "Time" label above a rounded pill displaying [formattedTime].
class GameTimerDisplay extends StatelessWidget {
  /// Pre-formatted time string, e.g. "01:30" or "1:30".
  final String formattedTime;

  const GameTimerDisplay({super.key, required this.formattedTime});

  /// Formats [duration] as `m:ss`, e.g. "1:23", for [formattedTime].
  static String format(Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final localizer = AppLocalizations.of(context);
    // Read as one phrase ("Time 1:23"), and scaled down if large text makes
    // it taller than the header bar. Not a live region: announcing every
    // second would drown out everything else.
    return MergeSemantics(
      child: FittedBox(fit: BoxFit.scaleDown, child: _content(localizer)),
    );
  }

  Widget _content(AppLocalizations localizer) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          localizer('general.time'),
          style: TextStyle(
            fontFamily: 'Quicksand',
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 2),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
          decoration: BoxDecoration(
            color: AppColors.timeContainer,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Text(
            formattedTime,
            style: const TextStyle(
              fontFamily: 'Quicksand',
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }
}
