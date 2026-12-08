import 'package:catrin_abi_bsl/shared/widgets/game_header_bar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pumpHeader(
    WidgetTester tester, {
    String scoreValue = '5',
    Widget? scoreChild,
    Widget centre = const SizedBox.expand(key: Key('centre')),
    double textScale = 1,
    VoidCallback? onBack,
  }) async {
    tester.view.physicalSize = const Size(500, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: Scaffold(
          body: GameHeaderBar(
            onBack: onBack ?? () {},
            // Short label: the test font draws every glyph a full em wide.
            scoreLabel: 'Hi',
            scoreValue: scoreValue,
            scoreChild: scoreChild,
            levelNumber: 3,
            centerContent: centre,
          ),
        ),
      ),
    );
  }

  Size scoreBox(WidgetTester tester) => tester.getSize(
    find
        .ancestor(of: find.text('Hi'), matching: find.byType(DecoratedBox))
        .first,
  );

  testWidgets('short score keeps the 104px circle', (tester) async {
    await pumpHeader(tester);
    expect(tester.takeException(), isNull);
    expect(scoreBox(tester), const Size(104, 104));
    // Centre starts 52px after the 48px arrow.
    expect(tester.getTopLeft(find.byKey(const Key('centre'))).dx, 16 + 100);
  });

  testWidgets('long score widens the box and pushes the centre right', (
    tester,
  ) async {
    await pumpHeader(tester, scoreValue: '123456');
    expect(tester.takeException(), isNull);
    final width = scoreBox(tester).width;
    expect(width, greaterThan(104));
    expect(
      tester.getTopLeft(find.byKey(const Key('centre'))).dx,
      moreOrLessEquals(16 + 100 + (width - 104)),
    );
  });

  testWidgets('scoreChild is scaled down rather than widening the box', (
    tester,
  ) async {
    await pumpHeader(
      tester,
      scoreValue: '',
      scoreChild: const SizedBox(width: 400, height: 40),
    );
    expect(tester.takeException(), isNull);
    expect(scoreBox(tester).width, 104);
  });

  testWidgets('large system text scales down instead of overflowing', (
    tester,
  ) async {
    await pumpHeader(
      tester,
      textScale: 2.5,
      centre: const GameTimerDisplay(formattedTime: '1:23'),
    );
    expect(tester.takeException(), isNull);
    expect(scoreBox(tester).height, 104);
  });

  testWidgets('screen readers get the back button, score and level', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    var backs = 0;
    await pumpHeader(tester, onBack: () => backs++);

    final back = find.bySemanticsLabel('Back');
    expect(back, findsOneWidget);
    expect(
      tester.getSemantics(back),
      matchesSemantics(label: 'Back', isButton: true, hasTapAction: true),
    );
    tester.semantics.tap(find.semantics.byLabel('Back'));
    expect(backs, 1);

    expect(
      tester.getSemantics(find.bySemanticsLabel('Hi 5')),
      matchesSemantics(label: 'Hi 5', isLiveRegion: true),
    );
    expect(find.bySemanticsLabel(RegExp(r'Level\s+3')), findsOneWidget);
    handle.dispose();
  });
}
