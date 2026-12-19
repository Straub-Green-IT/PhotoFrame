import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/features/index/working_set_pool.dart';
import 'package:mobile_app/features/slideshow/domain/burst.dart';
import 'package:mobile_app/features/slideshow/domain/slideshow_engine.dart';
import 'package:mobile_app/features/sources/domain/media_type.dart';
import 'package:mobile_app/features/sources/domain/photo_item.dart';

PhotoItem _item(String name, {String folder = 'f', DateTime? takenAt}) =>
    PhotoItem(
      id: '$folder/$name',
      sourceId: 's',
      folderId: folder,
      name: name,
      mediaType: MediaType.image,
      size: 1,
      mtime: DateTime(2024),
      takenAt: takenAt,
    );

void main() {
  test('the time is read from the file name', () {
    expect(takenTime(_item('PXL_20250219_184427610.jpg')),
        DateTime(2025, 2, 19, 18, 44, 27));
    expect(takenTime(_item('IMG_20250619_101530.jpg')),
        DateTime(2025, 6, 19, 10, 15, 30));
    expect(takenTime(_item('IMG-20260630-WA0015.jpg')), isNull);
    expect(takenTime(_item('Urlaub.jpg')), isNull);
  });

  test('photos minutes apart in one folder are a series', () {
    final a = _item('PXL_20250219_184427610.jpg');
    expect(sameBurst(a, _item('PXL_20250219_184501000.jpg')), isTrue);
    expect(sameBurst(a, _item('PXL_20250219_190000000.jpg')), isFalse);
    expect(sameBurst(a, _item('PXL_20250219_184501000.jpg', folder: 'other')),
        isFalse);
    expect(sameBurst(a, _item('Urlaub.jpg')), isFalse);
  });

  test('a series is spread out by the engine', () async {
    // Twelve series of three photos, taken one minute apart.
    final items = <String, PhotoItem>{};
    final pool = InMemoryWorkingSetPool(targetSize: 36);
    for (var s = 0; s < 12; s++) {
      for (var k = 0; k < 3; k++) {
        final item =
            _item('PXL_2025010${s + 1}_120${k}00000.jpg', folder: 'folder$s');
        items['s::${item.id}'] = item;
        pool.add(PoolEntry(
            sourceId: 's', itemId: item.id, addedToPoolAt: DateTime(2024)));
      }
    }
    final engine = SlideshowEngine(
      pool: pool,
      sources: const {},
      resolveItem: (e) async => items[e.key],
      similar: (a, b) => sameBurst(items[a.key]!, items[b.key]!),
    );
    final shown = <String>[];
    await engine.start();
    shown.add(engine.currentItem!.folderId);
    for (var i = 0; i < 7; i++) {
      await engine.skipToNext();
      shown.add(engine.currentItem!.folderId);
    }
    // No series twice within the last four photos.
    for (var i = 1; i < shown.length; i++) {
      final recent = shown.sublist(i > 4 ? i - 4 : 0, i);
      expect(recent, isNot(contains(shown[i])), reason: shown.join(' '));
    }
    await engine.dispose();
  });
}
