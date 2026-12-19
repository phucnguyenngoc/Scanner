import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const _cyan = Color(0xff65e7ee);
const _muted = Color(0xffb8cee6);
const _version = '0.2.0+5';

class IosProbe extends StatefulWidget {
  const IosProbe({super.key});

  @override
  State<IosProbe> createState() => _IosProbeState();
}

class _IosProbeState extends State<IosProbe> {
  static const _channel = MethodChannel('dnscanner/vision');
  String? _busy;
  String? _error;
  _Report? _report;

  Future<void> _run(String method) async {
    if (_busy != null) return;
    setState(() {
      _busy = method;
      _error = null;
      if (method == 'benchmark') _report = null;
    });
    try {
      if (method == 'copy') {
        await Clipboard.setData(ClipboardData(text: jsonEncode(_report!.json)));
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Đã sao chép kết quả JSON của 16 ảnh.'),
            ),
          );
        }
      } else {
        final response = await _channel.invokeMethod<Object?>(method);
        if (method == 'benchmark') _report = _Report.parse(response);
      }
    } on FormatException catch (error) {
      _error = error.message;
    } on PlatformException catch (error) {
      _error = error.message ?? 'Không thể thực hiện thao tác. Hãy thử lại.';
    } catch (_) {
      _error = switch (method) {
        'openCamera' =>
          'Không mở được camera. Hãy kiểm tra quyền camera trong Cài đặt.',
        'copy' => 'Không sao chép được kết quả. Hãy thử lại.',
        _ => 'Không đo được bộ ảnh. Hãy thử lại.',
      };
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Widget _button(String method, String label, {bool primary = false}) {
    final action = _busy == null ? () => _run(method) : null;
    final child = _busy == method
        ? const SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : Text(label);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 52),
      child: primary
          ? FilledButton(
              onPressed: action,
              style: FilledButton.styleFrom(
                backgroundColor: _cyan,
                foregroundColor: const Color(0xff072239),
              ),
              child: child,
            )
          : OutlinedButton(onPressed: action, child: child),
    );
  }

  @override
  Widget build(BuildContext context) {
    final report = _report;
    return Scaffold(
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Row(
                    children: [
                      Image(
                        image: AssetImage('assets/dnscanner_logo.png'),
                        width: 56,
                        height: 56,
                        excludeFromSemantics: true,
                      ),
                      SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'DNScanner',
                              style: TextStyle(
                                fontSize: 25,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              'iOS   ·   $_version',
                              style: TextStyle(color: _muted),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  const Text(
                    'Apple Vision',
                    style: TextStyle(color: _cyan, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Nhận diện tài liệu',
                    style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Xem bốn góc tài liệu qua camera hoặc đo độ chính xác trên 16 ảnh mẫu. Cả hai đều chạy ngoại tuyến.',
                    style: TextStyle(color: _muted, height: 1.45),
                  ),
                  const SizedBox(height: 20),
                  _button('openCamera', 'Mở camera', primary: true),
                  const SizedBox(height: 10),
                  _button('benchmark', 'Chạy 16 ảnh'),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          _error!,
                          style: const TextStyle(color: Color(0xffffb5ac)),
                        ),
                      ),
                    ),
                  if (report != null) ...[
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: const Color(0xff182b44),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _metric('Tìm thấy tài liệu', '${report.hits}/12'),
                          _metric(
                            'Nhận nhầm nền',
                            '${report.falsePositives}/4',
                          ),
                          _metric(
                            'Sai số góc trung bình',
                            report.mean == null
                                ? '—'
                                : '${report.mean!.toStringAsFixed(3)}%',
                          ),
                          _metric(
                            'Thời gian trung vị',
                            '${report.medianMs.toStringAsFixed(2)} ms',
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Sai số tính theo đường chéo ảnh trên các tài liệu nhận diện được.',
                            style: TextStyle(color: _muted),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _button('copy', 'Sao chép kết quả'),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _metric(String name, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      spacing: 12,
      children: [
        Text(name),
        Text(
          value,
          style: const TextStyle(color: _cyan, fontWeight: FontWeight.bold),
        ),
      ],
    ),
  );
}

class _Report {
  const _Report(
    this.images,
    this.hits,
    this.falsePositives,
    this.mean,
    this.medianMs,
  );

  final List<Map<String, Object?>> images;
  final int hits;
  final int falsePositives;
  final double? mean;
  final double medianMs;

  Map<String, Object?> get json => {
    'version': _version,
    'engine': 'Apple Vision',
    'hits': hits,
    'misses': 12 - hits,
    'falsePositives': falsePositives,
    'meanErrorPct': mean,
    'medianMs': medianMs,
    'images': images,
  };

  factory _Report.parse(Object? response) {
    if (response is! List || response.length != 16) {
      throw const FormatException('Không đủ 16 ảnh mẫu để tính kết quả.');
    }
    const invalid = FormatException(
      'Dữ liệu đo không hợp lệ. Hãy chạy lại bộ ảnh.',
    );
    final images = <Map<String, Object?>>[];
    final ids = <String>{};
    final times = <num>[];
    int documents = 0, hits = 0, falsePositives = 0;
    double sum = 0;
    for (final item in response) {
      if (item is! Map) throw invalid;
      final id = item['id'];
      final expected = item['expected'];
      final detected = item['detected'];
      final time = item['elapsedUs'];
      if (id is! String ||
          id.isEmpty ||
          !ids.add(id) ||
          expected is! bool ||
          detected is! bool ||
          time is! num ||
          !time.isFinite ||
          time < 0) {
        throw invalid;
      }
      times.add(time);
      if (expected) {
        documents++;
        if (detected) {
          final error = item['errorPct'];
          if (error is! num || !error.isFinite || error < 0) throw invalid;
          sum += error;
          hits++;
        }
      } else if (detected) {
        falsePositives++;
      }
      images.add(Map<String, Object?>.from(item));
    }
    if (documents != 12) throw invalid;
    times.sort();
    return _Report(
      images,
      hits,
      falsePositives,
      hits == 0 ? null : sum / hits,
      (times[7] + times[8]) / 2000,
    );
  }
}
