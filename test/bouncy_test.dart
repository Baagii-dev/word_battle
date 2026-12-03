import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:word_game/ui/widgets.dart';

void main() {
  double scale(WidgetTester tester) => tester
      .widget<ScaleTransition>(
        find.descendant(
          of: find.byType(Bouncy),
          matching: find.byType(ScaleTransition),
        ),
      )
      .scale
      .value;

  Future<void> pumpButton(WidgetTester tester) => tester.pumpWidget(
    MaterialApp(
      home: Center(
        child: Bouncy(
          child: GestureDetector(
            onTap: () {},
            child: const ColoredBox(
              color: Colors.red,
              child: SizedBox(width: 100, height: 50),
            ),
          ),
        ),
      ),
    ),
  );

  testWidgets('a quick tap springs back to full size', (tester) async {
    await pumpButton(tester);
    // Down and up in the same frame, before the press has moved.
    await tester.tap(find.byType(Bouncy));
    await tester.pumpAndSettle();
    expect(scale(tester), 1);
  });

  testWidgets('squashes while held', (tester) async {
    await pumpButton(tester);
    final finger = await tester.startGesture(
      tester.getCenter(find.byType(Bouncy)),
    );
    await tester.pumpAndSettle();
    expect(scale(tester), lessThan(0.99));
    await finger.up();
    await tester.pumpAndSettle();
    expect(scale(tester), 1);
  });
}
