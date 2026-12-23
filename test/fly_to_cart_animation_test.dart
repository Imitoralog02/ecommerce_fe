import 'package:ecommerce_fe/core/widgets/fly_to_cart_animation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'cart overlay animates and removes itself without parent-data errors',
    (tester) async {
      final start = GlobalKey();
      var completed = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => Column(
                children: [
                  SizedBox(key: start, width: 80, height: 80),
                  ElevatedButton(
                    onPressed: () => FlyToCartHelper.run(
                      context,
                      startKey: start,
                      thumbnail: const Text('Cart thumbnail'),
                      onComplete: () => completed++,
                    ),
                    child: const Text('Add'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Add'));
      await tester.pump();
      expect(find.text('Cart thumbnail'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump();
      expect(completed, 1);
      expect(find.text('Cart thumbnail'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
