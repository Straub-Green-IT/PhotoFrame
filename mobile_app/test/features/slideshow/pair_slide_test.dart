import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/features/slideshow/presentation/slideshow_screen.dart';

void main() {
  testWidgets('both photos get half of the screen', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: PairSlide(
        left: ColoredBox(key: Key('l'), color: Colors.red),
        right: ColoredBox(key: Key('r'), color: Colors.blue),
      ),
    ));
    final left = tester.getRect(find.byKey(const Key('l')));
    final right = tester.getRect(find.byKey(const Key('r')));
    expect(left.size, right.size);
    expect(left.right, lessThan(right.left));
    expect(left.height, 600);
    expect(left.width, 398);
  });
}
