import 'dart:convert';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'probe/camera_probe.dart';
import 'probe/detector.dart';

void main() {
  if (!kDebugMode || defaultTargetPlatform != TargetPlatform.android) {
    throw UnsupportedError('Thử nghiệm này chỉ chạy trên Android debug.');
  }
  runApp(const MaterialApp(debugShowCheckedModeBanner: false, home: Probe()));
}

class Probe extends StatefulWidget {
  const Probe({super.key});

  @override
  State<Probe> createState() => _ProbeState();
}

class _ProbeState extends State<Probe> {
  bool camera = false;
  bool running = false;
  String summary = '16 ảnh • 12 tài liệu và 4 ảnh nền';
  final rows = <String>[];

  Future<void> benchmark() async {
    setState(() {
      running = true;
      rows.clear();
      summary = 'Đang đo…';
    });
    try {
      final manifest = jsonDecode(
        await rootBundle.loadString('probe/manifest.json'),
      );
      final samples = manifest['samples'] as List;
      final native = <int>[], overhead = <int>[];
      int hits = 0, falsePositives = 0;
      double sum = 0;
      for (final sample in samples) {
        if (!mounted) return;
        final data = await rootBundle.load('probe/${sample["file"]}');
        final codec = await ui.instantiateImageCodec(
          Uint8List.sublistView(data),
        );
        final image = (await codec.getNextFrame()).image;
        codec.dispose();
        final width = image.width, height = image.height;
        final pixels = await image.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        );
        image.dispose();
        final frame = rgbaToYuv(width, height, Uint8List.sublistView(pixels!));
        if (native.isEmpty) {
          for (var i = 0; i < 3; i++) {
            await detect(frame);
          }
        }
        final timer = Stopwatch()..start();
        final result = await detect(frame);
        timer.stop();
        native.add(result.elapsedUs);
        overhead.add(timer.elapsedMicroseconds - result.elapsedUs);
        final expected = sample['corners'] as List?;
        final actual = result.corners;
        String label;
        double? error;
        if (expected == null) {
          if (actual != null) falsePositives++;
          label = actual == null ? 'Nền' : 'Nhận nhầm';
        } else if (actual == null) {
          label = 'Bỏ sót';
        } else {
          hits++;
          var distance = 0.0;
          for (int i = 0; i < 4; i++) {
            final dx = actual[2 * i] - (expected[i][0] as num);
            final dy = actual[2 * i + 1] - (expected[i][1] as num);
            distance += sqrt(dx * dx + dy * dy);
          }
          error = distance * 25 / sqrt(width * width + height * height);
          sum += error;
          label = '${error.toStringAsFixed(3)}%';
        }
        final id = sample['id'] as String;
        debugPrint(
          'DNPROBE ${jsonEncode({"id": id, "detected": actual != null, "errorPct": error, "nativeUs": native.last, "totalUs": timer.elapsedMicroseconds})}',
        );
        if (!mounted) return;
        setState(
          () => rows.add(
            '${id.split("_").first}   $label   •   ${timer.elapsedMilliseconds} ms',
          ),
        );
        await WidgetsBinding.instance.endOfFrame;
      }
      String median(List<int> values) {
        values.sort();
        final m = values.length ~/ 2;
        return ((values[m] + values[(values.length - 1) ~/ 2]) / 2000)
            .toStringAsFixed(2);
      }

      final mean = hits == 0 ? '—' : '${(sum / hits).toStringAsFixed(3)}%';
      summary =
          '$hits/12 tài liệu • $falsePositives/4 nền nhận nhầm\n'
          'Sai số góc trung bình $mean\n'
          'Trung vị Kotlin ${median(native)} ms • Cầu nối ${median(overhead)} ms';
    } catch (error) {
      summary = 'Không thể đo: $error';
    } finally {
      if (mounted) setState(() => running = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (camera) {
      return CameraProbe(onBenchmark: () => setState(() => camera = false));
    }
    return Scaffold(
      appBar: AppBar(title: const Text('DNScanner • Đo nhận diện')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(summary, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: running ? null : benchmark,
              child: const Text('Chạy 16 ảnh'),
            ),
            OutlinedButton(
              onPressed: running ? null : () => setState(() => camera = true),
              child: const Text('Thử camera'),
            ),
            if (running) LinearProgressIndicator(value: rows.length / 16),
            for (final row in rows) ListTile(title: Text(row)),
          ],
        ),
      ),
    );
  }
}
