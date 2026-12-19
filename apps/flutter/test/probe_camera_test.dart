import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../tool/probe/camera_probe.dart';

void main() {
  const frame = Size(640, 480);

  test('90 degree back sensor maps all four edges into portrait preview', () {
    const preview = Size(300, 400);
    Offset map(double x, double y) =>
        projectCorner(Offset(x, y), frame, preview, 90);
    expect(map(0, 0), const Offset(300, 0));
    expect(map(640, 0), const Offset(300, 400));
    expect(map(640, 480), const Offset(0, 400));
    expect(map(0, 480), Offset.zero);
    expect(map(160, 360), const Offset(75, 100));
  });

  test('270 degree back sensor maps in the opposite direction', () {
    expect(
      projectCorner(const Offset(160, 360), frame, const Size(300, 400), 270),
      const Offset(225, 300),
    );
  });

  test('landscape rotations preserve frame aspect', () {
    const point = Offset(160, 360);
    const preview = Size(320, 240);
    expect(projectCorner(point, frame, preview, 0), const Offset(80, 180));
    expect(projectCorner(point, frame, preview, 180), const Offset(240, 60));
  });
}
