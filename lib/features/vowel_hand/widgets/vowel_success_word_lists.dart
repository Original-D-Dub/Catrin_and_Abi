import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/localization/app_localizations.dart';

/// The word lists shown on the success overlay: words completed (Levels
/// 5 & 6) and bonus words found (BSL CCVC/CVCC levels), each in its own
/// white card. Use [maybe], which gives null when there are none.
class VowelSuccessWordLists extends StatelessWidget {
  const VowelSuccessWordLists._({
    required this.completedWords,
    required this.bonusWords,
    required this.localizer,
  });

  final List<String> completedWords;
  final List<String> bonusWords;
  final AppLocalizations localizer;

  /// Dark goldenrod for bonus words on the white card — the pot's gold,
  /// darkened enough to stay readable against white.
  static const Color _bonusWordColor = Color(0xFF8B6914);
  static const Color _completedWordColor = Color(0xFF2E7D32);

  /// The lists, or null when both are empty.
  static Widget? maybe({
    required List<String> completedWords,
    required List<String> bonusWords,
    required AppLocalizations localizer,
  }) {
    if (completedWords.isEmpty && bonusWords.isEmpty) return null;
    return VowelSuccessWordLists._(
      completedWords: completedWords,
      bonusWords: bonusWords,
      localizer: localizer,
    );
  }

  @override
  Widget build(BuildContext context) {
    final cards = [
      if (completedWords.isNotEmpty)
        _WordCard(
          title: localizer.translate('vowel_hand.words_completed'),
          words: completedWords,
          wordColor: _completedWordColor,
        ),
      if (bonusWords.isNotEmpty)
        _WordCard(
          title: localizer.translate('vowel_hand.bonus_words'),
          words: bonusWords,
          wordColor: _bonusWordColor,
        ),
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < cards.length; i++) ...[
          if (i > 0) const SizedBox(height: AppSizes.spacingMedium),
          cards[i],
        ],
      ],
    );
  }
}

/// A white card listing [words] under [title].
class _WordCard extends StatelessWidget {
  const _WordCard({
    required this.title,
    required this.words,
    required this.wordColor,
  });

  final String title;
  final List<String> words;
  final Color wordColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSizes.paddingMedium),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppSizes.borderRadiusLarge),
        boxShadow: const [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontFamily: 'Quicksand',
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Color(0xFF002D97),
            ),
          ),
          const SizedBox(height: 8),
          for (final w in words)
            Text(
              w,
              style: TextStyle(
                fontFamily: 'Quicksand',
                fontSize: 20,
                color: wordColor,
              ),
            ),
        ],
      ),
    );
  }
}
