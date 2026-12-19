import 'package:dnscanner/main.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('dnscanner/vision');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    messenger.setMockMethodCallHandler(channel, null);
  });

  testWidgets(
    'iOS opens camera only on tap and reports misses and false positives',
    (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      final calls = <String>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call.method);
        if (call.method == 'openCamera') return null;
        return List.generate(
          16,
          (i) => {
            'id': 'sample$i',
            'expected': i < 12,
            'detected': i < 11 || i == 12,
            'errorPct': i < 11 ? 0.5 : null,
            'elapsedUs': (i + 1) * 1000,
          },
        );
      });
      await tester.pumpWidget(const MainApp());
      expect(calls, isEmpty);
      await tester.tap(find.text('Mở camera'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Chạy 16 ảnh'));
      await tester.pumpAndSettle();
      expect(calls, ['openCamera', 'benchmark']);
      expect(find.textContaining('11/12'), findsOneWidget);
      expect(find.textContaining('1/4'), findsOneWidget);
      expect(find.textContaining('0.500%'), findsOneWidget);
      expect(find.textContaining('8.50 ms'), findsOneWidget);
      debugDefaultTargetPlatformOverride = null;
    },
  );

  testWidgets('incomplete corpus is not shown as a successful measurement', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    messenger.setMockMethodCallHandler(channel, (_) async => []);
    await tester.pumpWidget(const MainApp());
    await tester.tap(find.text('Chạy 16 ảnh'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Không đủ 16 ảnh'), findsOneWidget);
    expect(find.text('Sao chép kết quả'), findsNothing);
    debugDefaultTargetPlatformOverride = null;
  });
}
