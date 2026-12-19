import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../tool/probe/detector.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('dnscanner/detector');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test('uses Kotlin corpus YUV conversion including odd right edge', () async {
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'detect');
      final data = call.arguments as Map;
      expect(data['yStride'], 3);
      expect(data['uvStride'], 2);
      expect(data['uvPixelStride'], 1);
      expect(data['y'], [16, 235, 82]);
      expect(data['u'], [128, 90]);
      expect(data['v'], [128, 240]);
      return {'corners': null, 'elapsedUs': 77};
    });
    final frame = rgbaToYuv(
      3,
      1,
      Uint8List.fromList([0, 0, 0, 255, 255, 255, 255, 255, 255, 0, 0, 255]),
    );
    final result = await detect(frame);
    expect(result.corners, isNull);
    expect(result.elapsedUs, 77);
  });
}
