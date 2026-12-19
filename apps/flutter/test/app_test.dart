import 'package:dnscanner/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('identifies the offline preview on startup', (tester) async {
    await tester.pumpWidget(const MainApp());
    expect(find.text('DNScanner'), findsOneWidget);
    expect(find.text('Bản thử nghiệm Flutter'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
