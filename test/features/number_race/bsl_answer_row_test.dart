import 'package:catrin_abi_bsl/features/number_race/widgets/bsl_answer_row.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Empty options render the three placeholder slots, which take the same
  // size as real buttons without loading any sign art.
  Future<List<Size>> slotSizes(
    WidgetTester tester, {
    required bool square,
    required bool showDigits,
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: BslAnswerRow(
              options: const [],
              showDigits: showDigits,
              square: square,
              enabled: true,
              onTap: (_) {},
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    return tester
        .widgetList<Container>(find.byType(Container))
        .map((c) => tester.getSize(find.byWidget(c)))
        .toList();
  }

  testWidgets('square mode gives three large squares', (tester) async {
    final sizes = await slotSizes(tester, square: true, showDigits: false);
    expect(sizes, hasLength(3));
    for (final s in sizes) {
      expect(s.width, s.height);
      // (390 / 3) - 2 * 4px gaps.
      expect(s.width, moreOrLessEquals(122, epsilon: 0.5));
    }
  });

  testWidgets('standard mode keeps the original taller buttons', (
    tester,
  ) async {
    final sizes = await slotSizes(tester, square: false, showDigits: true);
    expect(sizes, hasLength(3));
    for (final s in sizes) {
      // (390 / 3) - 2 * 8px gaps, with the digit under a 72px sign.
      expect(s.width, moreOrLessEquals(114, epsilon: 0.5));
      expect(s.height, greaterThan(s.width));
    }
  });

  testWidgets('square mode scales signs up to 4px inside the border', (
    tester,
  ) async {
    // The screenshot device: 414pt wide, as in the game (12px row padding).
    tester.view.physicalSize = const Size(414, 896);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: BslAnswerRow(
                options: const [1, 2, 3],
                showDigits: false,
                square: true,
                enabled: true,
                onTap: (_) {},
              ),
            ),
          ),
        ),
      ),
    );
    // Let the sign art decode so the images take their real size.
    await tester.runAsync(() async {
      for (final image in tester.widgetList<Image>(find.byType(Image))) {
        await precacheImage(image.image, tester.element(find.byWidget(image)));
      }
    });
    await tester.pump();
    expect(tester.takeException(), isNull);

    final images = find.byType(Image);
    expect(images, findsNWidgets(3));
    for (var i = 0; i < 3; i++) {
      final image = images.at(i);
      final button = find
          .ancestor(of: image, matching: find.byType(Container))
          .first;
      final buttonRect = tester.getRect(button);
      // Global corners include FittedBox's scaling.
      final signRect = Rect.fromPoints(
        tester.getTopLeft(image),
        tester.getBottomRight(image),
      );
      expect(buttonRect.width, buttonRect.height);
      // Border 3px, then the 4px gap, on every side.
      const inset = 3.0 + 4.0;
      expect(signRect.left - buttonRect.left, moreOrLessEquals(inset));
      expect(buttonRect.right - signRect.right, moreOrLessEquals(inset));
      expect(signRect.top - buttonRect.top, moreOrLessEquals(inset));
      expect(buttonRect.bottom - signRect.bottom, moreOrLessEquals(inset));
    }
  });
}
