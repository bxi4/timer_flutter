import 'package:flutter_test/flutter_test.dart';
import 'package:gambaz_flutter/main.dart';

void main() {
  testWidgets('App loads smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const TimerApp());
    expect(find.text('المؤقتات'), findsWidgets);
  });
}
