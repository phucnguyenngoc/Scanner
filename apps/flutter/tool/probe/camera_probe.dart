import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'detector.dart';

/// The coordinates are relative to CameraPreview, excluding its letterbox.
Offset projectCorner(Offset point, Size frame, Size preview, int rotation) {
  final x = point.dx / frame.width;
  final y = point.dy / frame.height;
  final normalized = switch (rotation % 360) {
    90 => Offset(1 - y, x),
    180 => Offset(1 - x, 1 - y),
    270 => Offset(y, 1 - x),
    _ => Offset(x, y),
  };
  return Offset(normalized.dx * preview.width, normalized.dy * preview.height);
}

class CameraProbe extends StatefulWidget {
  const CameraProbe({super.key, required this.onBenchmark});

  final VoidCallback onBenchmark;

  @override
  State<CameraProbe> createState() => _CameraProbeState();
}

class _CameraProbeState extends State<CameraProbe> with WidgetsBindingObserver {
  CameraController? _camera;
  Future<void> _operations = Future.value();
  bool _processing = false;
  String? _error;
  final _timer = Stopwatch();
  int _count = 0;
  double _fps = 0;
  Detection? _result;
  Size _frameSize = Size.zero;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _schedule(true);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _schedule(true);
    } else if (state == AppLifecycleState.inactive) {
      _schedule(false);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _schedule(false);
    super.dispose();
  }

  // A permission prompt may pause the app during initialize().
  void _schedule(bool open) {
    _operations = _operations.then((_) async {
      try {
        final previous = _camera;
        _camera = null;
        if (mounted) {
          setState(() {
            _result = null;
            _error = null;
          });
        }
        await previous?.dispose();
        if (!open || !mounted) return;
        final cameras = await availableCameras();
        if (!mounted) return;
        final back = cameras.firstWhere(
          (camera) => camera.lensDirection == CameraLensDirection.back,
        );
        final camera = CameraController(
          back,
          ResolutionPreset.medium,
          imageFormatGroup: ImageFormatGroup.yuv420,
          enableAudio: false,
        );
        _camera = camera;
        await camera.initialize();
        if (!mounted) return;
        _count = 0;
        _fps = 0;
        _timer
          ..reset()
          ..start();
        await camera.startImageStream((frame) => _process(camera, frame));
        if (mounted) setState(() {});
      } on Exception catch (error) {
        if (mounted) setState(() => _error = 'Không mở được camera: $error');
      } on StateError {
        if (mounted) setState(() => _error = 'Không tìm thấy camera sau.');
      }
    });
  }

  Future<void> _process(CameraController camera, CameraImage frame) async {
    if (_processing || !mounted || camera != _camera || _error != null) return;
    _processing = true;
    try {
      final detection = await detectFrame(frame);
      if (!mounted || camera != _camera) return;
      _count++;
      if (_timer.elapsedMilliseconds >= 1000) {
        _fps = 1000000 * _count / _timer.elapsedMicroseconds;
        _count = 0;
        _timer.reset();
      }
      setState(() {
        _frameSize = Size(frame.width.toDouble(), frame.height.toDouble());
        _result = detection;
      });
    } catch (error) {
      if (mounted && camera == _camera) {
        setState(() => _error = 'Lỗi nhận diện: $error');
      }
    } finally {
      _processing = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final camera = _camera;
    final result = _result;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Thử camera'),
        actions: [
          TextButton(
            key: const Key('benchmark'),
            onPressed: widget.onBenchmark,
            child: const Text('Đo hiệu năng'),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: _error != null
                    ? TextButton(
                        onPressed: () => _schedule(true),
                        child: Text(
                          '$_error\nThử lại',
                          style: const TextStyle(color: Colors.white),
                        ),
                      )
                    : camera == null || !camera.value.isInitialized
                    ? const CircularProgressIndicator()
                    : CameraPreview(
                        camera,
                        child: ValueListenableBuilder<CameraValue>(
                          valueListenable: camera,
                          builder: (_, value, _) {
                            final deviceRotation =
                                switch (value.deviceOrientation) {
                                  DeviceOrientation.portraitUp => 0,
                                  DeviceOrientation.landscapeLeft => 90,
                                  DeviceOrientation.portraitDown => 180,
                                  DeviceOrientation.landscapeRight => 270,
                                };
                            return CustomPaint(
                              painter: _Outline(
                                result?.corners,
                                _frameSize,
                                camera.description.sensorOrientation -
                                    deviceRotation,
                              ),
                            );
                          },
                        ),
                      ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                '${_fps.toStringAsFixed(1)} FPS · '
                '${result == null ? "—" : (result.elapsedUs / 1000).toStringAsFixed(1)} ms/ảnh',
                style: const TextStyle(color: Colors.white, fontSize: 18),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Outline extends CustomPainter {
  const _Outline(this.corners, this.frame, this.rotation);
  final List<double>? corners;
  final Size frame;
  final int rotation;

  @override
  void paint(Canvas canvas, Size size) {
    final points = corners;
    if (points == null || points.length != 8 || frame.isEmpty) return;
    final path = Path()
      ..addPolygon([
        for (int i = 0; i < 8; i += 2)
          projectCorner(
            Offset(points[i], points[i + 1]),
            frame,
            size,
            rotation,
          ),
      ], true);
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.greenAccent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(_Outline oldDelegate) =>
      oldDelegate.corners != corners ||
      oldDelegate.frame != frame ||
      oldDelegate.rotation != rotation;
}
