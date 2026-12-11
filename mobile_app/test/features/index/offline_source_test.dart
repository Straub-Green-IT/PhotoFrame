import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/core/errors/failure.dart';
import 'package:mobile_app/core/utils/cancellation_token.dart';
import 'package:mobile_app/core/utils/result.dart';
import 'package:mobile_app/features/index/source_indexer.dart';
import 'package:mobile_app/features/slideshow/presentation/slideshow_screen.dart';
import 'package:mobile_app/features/sources/domain/photo_folder.dart';
import 'package:mobile_app/features/sources/domain/photo_item.dart';
import 'package:mobile_app/features/sources/mock/mock_photo_source.dart';

/// A source that is offline: it answers with error results, it does not throw.
class _OfflineSource extends MockPhotoSource {
  @override
  Stream<Result<PhotoItem>> listImages(PhotoFolder folder,
          {bool recursive = true, CancellationToken? token}) =>
      Stream.value(Result.err(const NetworkError('offline')));
}

void main() {
  test('crawlSource reports error results instead of hiding them', () async {
    final failures = <Object>[];
    final items = await crawlSource(_OfflineSource(), onError: failures.add);
    expect(items, isEmpty);
    expect(failures, isNotEmpty);
  });

  test('clearNetworkCache with maxBytes removes only the oldest files',
      () async {
    final dir = await Directory.systemTemp.createTemp('trim_test_');
    addTearDown(() => dir.delete(recursive: true));
    Future<File> file(String name, int minutesOld) async {
      final f = await File('${dir.path}/$name')
          .writeAsBytes(List<int>.filled(100, 0));
      await f.setLastModified(
          DateTime.now().subtract(Duration(minutes: minutesOld)));
      return f;
    }

    final old = await file('smb_old', 60);
    final newer = await file('smb_newer', 30);
    final other = await file('unrelated', 90);

    await clearNetworkCache(directory: dir, maxBytes: 150);

    expect(await old.exists(), isFalse);
    expect(await newer.exists(), isTrue);
    expect(await other.exists(), isTrue);
  });
}
