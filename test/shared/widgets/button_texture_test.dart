import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:catrin_abi_bsl/core/constants/app_colors.dart';
import 'package:catrin_abi_bsl/shared/widgets/button.dart';

void main() {
  for (final (name, button, colours) in [
    (
      'PrimaryButton',
      PrimaryButton(label: 'Play', onPressed: () {}),
      const [
        AppColors.buttonPrimaryGradStart,
        AppColors.buttonPrimaryGrad1,
        AppColors.buttonPrimaryGrad1,
        AppColors.buttonPrimaryGradEnd,
      ],
    ),
    (
      'SecondaryButton',
      SecondaryButton(label: 'Play', onPressed: () {}),
      const [
        Color(0xFFFF62A1),
        AppColors.abiPink,
        AppColors.abiPink,
        Color(0xFFBD0745),
      ],
    ),
    (
      'TertiaryButton',
      TertiaryButton(label: 'Play', onPressed: () {}),
      const [
        Color(0xFF5FBBE1),
        Color(0xFF3979A7),
        Color(0xFF3979A7),
        Color(0xFF185B8D),
      ],
    ),
    (
      'WarningButton',
      WarningButton(label: 'Play', onPressed: () {}),
      const [
        AppColors.buttonWarningGradStart,
        AppColors.accentRed,
        AppColors.accentRed,
        AppColors.buttonWarningGradEnd,
      ],
    ),
  ]) {
    testWidgets('$name is a borderless gradient felt patch', (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: Center(child: button)),
      ));
      // One felt painter draws fill, texture and stitching, with the label
      // as its child on top.
      final feltFinder = find.byWidgetPredicate((w) =>
          w is CustomPaint &&
          w.painter.runtimeType.toString() == '_FeltPainter');
      dynamic felt() => tester.widget<CustomPaint>(feltFinder).painter;

      // Let the texture asset load.
      await tester.runAsync(() async {
        for (var i = 0; i < 20; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 20));
          await tester.pump();
          if (felt().texture != null) break;
        }
      });

      expect(feltFinder, findsOneWidget);
      expect(felt().texture, isNotNull, reason: 'texture image loaded');
      final gradient = felt().gradient as LinearGradient;
      expect(gradient.colors, colours);
      expect(gradient.stops, [0.0, 0.1, 0.9, 1.0]);
      expect(find.descendant(of: feltFinder, matching: find.text('Play')),
          findsWidgets);

      // No border: nothing pads the button in for a stroke ring.
      expect(
          tester
              .widgetList<Padding>(find.ancestor(
                  of: find.byType(ElevatedButton),
                  matching: find.byType(Padding)))
              .where((p) => p.padding == const EdgeInsets.all(4)),
          isEmpty);
    });
  }

  testWidgets('backgroundColor replaces the gradient with a solid fill',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Center(
          child: PrimaryButton(
              label: 'Play', backgroundColor: Colors.orange, onPressed: () {}),
        ),
      ),
    ));
    final gradients = tester
        .widgetList<DecoratedBox>(find.descendant(
            of: find.byType(ElevatedButton),
            matching: find.byType(DecoratedBox)))
        .map((b) => b.decoration)
        .whereType<BoxDecoration>()
        .where((d) => d.gradient != null);
    expect(gradients, isEmpty);
  });
}
