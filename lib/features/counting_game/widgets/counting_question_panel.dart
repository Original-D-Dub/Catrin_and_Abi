import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../shared/widgets/paper_texture_overlay.dart';
import '../../../shared/widgets/torn_paper_panel.dart';
import '../providers/counting_game_provider.dart';

/// The question on torn, textured paper above the play area — "How many
/// red dots?", "How many altogether?" and so on.
///
/// Keyed per question, so each new question fades in with a fresh tear and
/// its own patch of texture. Sits in its own [RepaintBoundary]: the torn
/// paper and texture are costly to paint, and this keeps the answer
/// buttons' animated signs and fades from repainting it.
class CountingQuestionPanel extends StatelessWidget {
  const CountingQuestionPanel({
    super.key,
    required this.round,
    required this.colours,
    required this.questionType,
    required this.roundNumber,
    required this.localizer,
  });

  final CountingRound round;
  final DotColourPair colours;
  final QuestionType questionType;
  final int roundNumber;
  final AppLocalizations localizer;

  static const TextStyle _textStyle = TextStyle(
    fontFamily: 'OpenDyslexic',
    fontSize: AppSizes.fontSizeLarge,
    // -1% of the font size.
    letterSpacing: -0.01 * AppSizes.fontSizeLarge,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  static const EdgeInsets _textPadding = EdgeInsets.symmetric(
    horizontal: AppSizes.paddingLarge,
    vertical: AppSizes.spacingSmall,
  );

  /// Inner shadow: 16% black, 8px blur, cast at 45° (light from the top
  /// right, so the shadow sits along the top and right inside edges),
  /// 4px distance — matching Number Race's racer cards.
  static final BoxShadow _innerShadow = BoxShadow(
    color: Colors.black.withValues(alpha: 0.16),
    blurRadius: 8,
    offset: Offset.fromDirection(3 * pi / 4, 4),
  );

  /// Height of the question paper for one or two lines; it grows taller
  /// when the question wraps onto a third line (see [heightFor]).
  static const double minHeight = 80;

  /// Height this panel will be when laid out [width] wide: [minHeight], or
  /// taller if the question needs more room. Lets the play area keep clear
  /// of the panel's overlap before anything is laid out.
  double heightFor(BuildContext context, double width) {
    final textWidth =
        width -
        TornPaperPanel.horizontalPaddingFor(context) -
        _textPadding.horizontal;
    final painter = TextPainter(
      text: TextSpan(text: _questionText(), style: _textStyle),
      textAlign: TextAlign.center,
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout(maxWidth: max(0.0, textWidth));
    final height = painter.height + _textPadding.vertical;
    painter.dispose();
    return max(minHeight, height);
  }

  /// Spreads the question boxes' texture windows across the paper image:
  /// golden-ratio steps give each question a distinct, well-separated
  /// (x, y) fraction — the same spread as the level select tiles.
  static Offset _textureOffset(int index) {
    const phi = 0.6180339887;
    const phi2 = 0.7548776662;
    return Offset((0.31 + index * phi) % 1.0, (0.57 + index * phi2) % 1.0);
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        // Textured white paper with torn edges; keyed per question so
        // each new question gets a fresh tear and its own patch of
        // texture.
        child: TornPaperPanel(
          key: ValueKey('$roundNumber-$questionType'),
          shadow: BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 6,
            offset: const Offset(2, 3),
          ),
          innerShadow: _innerShadow,
          texture: PaperTextureOverlay(
            textureOffset: _textureOffset(
              roundNumber * QuestionType.values.length + questionType.index,
            ),
            blendMode: BlendMode.srcATop,
          ),
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: minHeight),
            padding: _textPadding,
            alignment: Alignment.center,
            child: Text(
              _questionText(),
              textAlign: TextAlign.center,
              style: _textStyle,
            ),
          ),
        ),
      ),
    );
  }

  String _questionText() {
    final type = questionType;
    final objectA = round.objectA;
    final objectB = round.objectB;
    if (objectA != null && objectB != null) {
      return _objectQuestionText(objectA, objectB);
    }

    // Levels 10 & 11 colour each group by its own count value, so the
    // colour name asked about must reflect that round's actual counts
    // rather than a level-fixed nameA/nameB.
    final String nameA = colours.isSplitFives(round)
        ? splitFivesNameA
        : colours.usesNumberColours
        ? numberColourNames[round.countA]!
        : colours.nameA!;
    final String nameB = colours.isSplitFives(round)
        ? splitFivesNameB
        : colours.usesNumberColours
        ? numberColourNames[round.countB]!
        : colours.nameB!;

    // 5 + 5 on "Add to 10": "How many light/dark yellow dots are there?".
    if (colours.isSplitFives(round) && type != QuestionType.total) {
      final name = type == QuestionType.colourA ? nameA : nameB;
      return localizer(
        'counting_game.question_total_single',
      ).replaceAll('{colour}', localizer('counting_game.colour.$name'));
    }

    switch (type) {
      case QuestionType.colourA:
        return localizer(
          'counting_game.question_colour',
        ).replaceAll('{colour}', localizer('counting_game.colour.$nameA'));
      case QuestionType.colourB:
        return localizer(
          'counting_game.question_colour',
        ).replaceAll('{colour}', localizer('counting_game.colour.$nameB'));
      case QuestionType.total:
        return colours.singleGroup
            ? localizer(
                'counting_game.question_total_single',
              ).replaceAll('{colour}', localizer('counting_game.colour.$nameA'))
            : localizer('counting_game.question_total_multi');
    }
  }

  /// Questions for picture rounds. Whole sentences per object (and colour)
  /// rather than templates, so Welsh can use the right noun and mutate the
  /// colour after a feminine noun (e.g. "Sawl het binc?").
  String _objectQuestionText(CountingObject objectA, CountingObject objectB) {
    final type = questionType;
    const base = 'counting_game.object';
    // "Add to 10": a different object in each group.
    if (objectA != objectB) {
      return switch (type) {
        QuestionType.colourA => localizer('$base.${objectA.name}.how_many'),
        QuestionType.colourB => localizer('$base.${objectB.name}.how_many'),
        QuestionType.total => localizer('$base.altogether'),
      };
    }
    final object = '$base.${objectA.name}';
    if (colours.singleGroup || colours.usesNumberColours) {
      return localizer('$object.total');
    }
    return switch (type) {
      QuestionType.colourA => localizer('$object.${colours.nameA}'),
      QuestionType.colourB => localizer('$object.${colours.nameB}'),
      QuestionType.total => localizer('$object.altogether'),
    };
  }
}
