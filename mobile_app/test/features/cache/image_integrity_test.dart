import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/core/observability/error_reporter.dart';
import 'package:mobile_app/features/cache/small_photo_cache.dart';

/// A JPEG with real segments: SOI, an APP1 that carries a thumbnail of its own
/// (with an end marker), the frame header, the scan header and picture data.
List<int> _jpeg({required bool complete, int width = 4000, int height = 3000}) {
  final thumbnail = [0xFF, 0xD8, 1, 2, 3, 0xFF, 0xD9];
  final app1 = [...thumbnail, ...List<int>.filled(20, 7)];
  List<int> segment(int marker, List<int> payload) => [
        0xFF,
        marker,
        (payload.length + 2) >> 8,
        (payload.length + 2) & 0xFF,
        ...payload
      ];
  return [
    0xFF,
    0xD8,
    ...segment(0xE1, app1),
    ...segment(0xC0, [
      8,
      height >> 8,
      height & 0xFF,
      width >> 8,
      width & 0xFF,
      1,
      1,
      0x11,
      0
    ]),
    ...segment(0xDA, [1, 1, 0]),
    ...List<int>.filled(5000, 0x42),
    if (complete) ...[0xFF, 0xD9],
  ];
}

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('integrity_'));
  tearDown(() => dir.deleteSync(recursive: true));

  File write(String name, List<int> bytes) =>
      File('${dir.path}/$name')..writeAsBytesSync(bytes);

  test(
      'a cut JPEG is not complete although its EXIF thumbnail has an end marker',
      () async {
    expect(
        await SmallPhotoCache.looksComplete(
            write('whole.jpg', _jpeg(complete: true)), 0),
        isTrue);
    expect(
        await SmallPhotoCache.looksComplete(
            write('cut.jpg', _jpeg(complete: false)), 0),
        isFalse);
  });

  test('image size is read from the JPEG header', () async {
    expect(
        await SmallPhotoCache.imageSize(
            write('a.jpg', _jpeg(complete: true, width: 8000, height: 1500))),
        (8000, 1500));
    expect(await SmallPhotoCache.imageSize(write('b.jpg', [1, 2, 3])), isNull);
  });

  test('a photo problem is reported once per kind and interval', () {
    final t = DateTime(2026, 12, 1, 12);
    expect(reportPhotoProblem('test_kind_a', {}, now: t), isTrue);
    expect(
        reportPhotoProblem('test_kind_a', {},
            now: t.add(const Duration(minutes: 5))),
        isFalse);
    expect(reportPhotoProblem('test_kind_b', {}, now: t), isTrue);
    expect(
        reportPhotoProblem('test_kind_a', {},
            now: t.add(const Duration(minutes: 31))),
        isTrue);
  });

  test('nothing is reported while error reports are switched off', () {
    setErrorReportingEnabled(false);
    addTearDown(() => setErrorReportingEnabled(true));
    expect(reportPhotoProblem('test_kind_off', {}), isFalse);
  });
}
