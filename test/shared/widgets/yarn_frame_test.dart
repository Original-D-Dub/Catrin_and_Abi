import 'package:catrin_abi_bsl/shared/widgets/yarn_frame.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pump(WidgetTester tester, Widget frame) =>
      tester.pumpWidget(MaterialApp(home: Center(child: frame)));

  testWidgets('child sits inside the yarn and padding', (tester) async {
    await pump(
      tester,
      const YarnFrame(
        width: 200,
        height: 120,
        color: Colors.white,
        padding: EdgeInsets.all(5),
        clipChild: true,
        child: SizedBox.expand(key: Key('child')),
      ),
    );
    expect(tester.takeException(), isNull);
    final frame = tester.getRect(find.byType(YarnFrame));
    final child = tester.getRect(find.byKey(const Key('child')));
    expect(frame.size, const Size(200, 120));
    expect(child, frame.deflate(kYarnThickness + 5));
  });

  testWidgets('circle variant paints without errors', (tester) async {
    await pump(
      tester,
      const YarnFrame(
        width: 100,
        height: 100,
        circle: true,
        clipChild: true,
        child: SizedBox.expand(),
      ),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('a frame too small for the yarn paints nothing', (tester) async {
    await pump(
      tester,
      const YarnFrame(width: 6, height: 6, child: SizedBox.shrink()),
    );
    expect(tester.takeException(), isNull);
  });
}
