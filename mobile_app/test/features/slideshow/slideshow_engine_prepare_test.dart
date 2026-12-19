import 'dart:async';

import 'package:mobile_app/features/index/working_set_pool.dart';
import 'package:mobile_app/features/slideshow/domain/slideshow_engine.dart';
import 'package:mobile_app/features/sources/domain/media_type.dart';
import 'package:mobile_app/features/sources/domain/photo_item.dart';
import 'package:test/test.dart';

void main() {
  SlideshowEngine engine(Future<bool> Function(PhotoItem) prepare) {
    final pool = InMemoryWorkingSetPool(targetSize: 4);
    for (var i = 0; i < 4; i++) {
      pool.add(PoolEntry(
          sourceId: 's', itemId: 'p$i', addedToPoolAt: DateTime(2024)));
    }
    return SlideshowEngine(
      pool: pool,
      sources: const {},
      resolveItem: (e) async => PhotoItem(
        id: e.itemId,
        sourceId: e.sourceId,
        folderId: '',
        name: e.itemId,
        mediaType: MediaType.image,
        size: 1,
        mtime: DateTime(2024),
      ),
      prepare: prepare,
    );
  }

  test('the current photo stays until the next one is loaded', () async {
    final loaded = Completer<bool>();
    final e = engine((_) => loaded.future);
    await e.start();
    final first = e.currentItem;
    expect(first, isNotNull, reason: 'the first photo does not wait');

    final advance = e.skipToNext();
    await Future<void>.delayed(Duration.zero);
    expect(e.currentItem, same(first));

    loaded.complete(true);
    await advance;
    expect(e.currentItem?.id, isNot(first?.id));
    await e.dispose();
  });

  test('a photo that cannot be loaded is skipped for another one', () async {
    final asked = <String>[];
    final e = engine((item) async {
      asked.add(item.id);
      return asked.length > 1;
    });
    await e.start();
    await e.skipToNext();
    expect(asked, hasLength(2));
    expect(e.currentItem?.id, asked.last);
    await e.dispose();
  });

  test('nothing loadable: the current photo stays and nothing hangs', () async {
    final e = engine((_) async => false);
    await e.start();
    final first = e.currentItem;
    await e.skipToNext();
    expect(e.currentItem, same(first));
    await e.dispose();
  });

  test('disposing while a photo loads does not throw', () async {
    final loaded = Completer<bool>();
    final e = engine((_) => loaded.future);
    await e.start();
    final advance = e.skipToNext();
    await Future<void>.delayed(Duration.zero);
    await e.dispose();
    loaded.complete(true);
    await advance;
    expect(e.isRunning, isFalse);
  });

  test('a photo taken for a pair does not come up next', () async {
    final e = engine((_) async => true);
    await e.start();
    final upcoming = e.upcomingEntries(3);
    final taken = upcoming.first;
    e.takeFromUpcoming(taken);
    await e.skipToNext();
    expect(e.currentItem?.id, upcoming[1].itemId);
    await e.dispose();
  });
}
