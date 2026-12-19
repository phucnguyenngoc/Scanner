import 'package:camera/camera.dart';
import 'package:flutter/services.dart';

const _channel = MethodChannel('dnscanner/detector');

class Detection {
  const Detection(this.corners, this.elapsedUs);
  final List<double>? corners;
  final int elapsedUs;
}

Future<Detection> detect(Map<String, Object> frame) async {
  final result = await _channel.invokeMapMethod<String, dynamic>(
    'detect',
    frame,
  );
  if (result == null) throw StateError('Không nhận được kết quả nhận diện');
  final corners = (result['corners'] as List?)?.cast<double>();
  if (corners != null && corners.length != 8) {
    throw const FormatException('Cần tọa độ của bốn góc');
  }
  return Detection(corners, result['elapsedUs'] as int);
}

Future<Detection> detectFrame(CameraImage frame) {
  final planes = frame.planes;
  if (planes.length != 3 ||
      planes.first.bytesPerPixel != 1 ||
      planes[1].bytesPerRow != planes[2].bytesPerRow ||
      planes[1].bytesPerPixel != planes[2].bytesPerPixel) {
    throw const FormatException('Camera cần trả về YUV 4:2:0');
  }
  return detect({
    'width': frame.width,
    'height': frame.height,
    'y': planes.first.bytes,
    'yStride': planes.first.bytesPerRow,
    'u': planes[1].bytes,
    'v': planes[2].bytes,
    'uvStride': planes[1].bytesPerRow,
    'uvPixelStride': planes[1].bytesPerPixel ?? 1,
  });
}

// Match GroundTruthCorpus.decodeImageToYuv420, including 2x2 chroma averaging.
Map<String, Object> rgbaToYuv(int width, int height, Uint8List bytes) {
  final y = Uint8List(width * height);
  final stride = (width + 1) ~/ 2;
  final u = Uint8List(stride * ((height + 1) ~/ 2));
  final v = Uint8List(u.length);
  for (int row = 0; row < height; row += 2) {
    for (int col = 0; col < width; col += 2) {
      int red = 0, green = 0, blue = 0;
      for (int p = 0; p < 4; p++) {
        final index =
            (row + p ~/ 2).clamp(0, height - 1) * width +
            (col + p % 2).clamp(0, width - 1);
        final i = index * 4;
        final r = bytes[i], g = bytes[i + 1], b = bytes[i + 2];
        y[index] = ((66 * r + 129 * g + 25 * b + 128) >> 8) + 16;
        red += r;
        green += g;
        blue += b;
      }
      final r = red >> 2, g = green >> 2, b = blue >> 2;
      final i = (row ~/ 2) * stride + col ~/ 2;
      u[i] = ((-38 * r - 74 * g + 112 * b + 128) >> 8) + 128;
      v[i] = ((112 * r - 94 * g - 18 * b + 128) >> 8) + 128;
    }
  }
  return {
    'width': width,
    'height': height,
    'y': y,
    'u': u,
    'v': v,
    'yStride': width,
    'uvStride': stride,
    'uvPixelStride': 1,
  };
}
