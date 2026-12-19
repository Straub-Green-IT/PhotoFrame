import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/features/index/nas_window.dart';
import 'package:mobile_app/features/settings/domain/app_settings.dart';
import 'package:mobile_app/features/sources/domain/media_type.dart';
import 'package:mobile_app/features/sources/domain/photo_item.dart';

PhotoItem _item(String path) => PhotoItem(
      id: path,
      sourceId: 's',
      folderId: '',
      name: path.split('/').last,
      mediaType: MediaType.image,
      size: 1,
      mtime: DateTime(2024),
    );

void main() {
  const on = AppSettings(
    smallPhotoPreparation: true,
    nasWindowEnabled: true,
    nasWindowStartMinutes: 18 * 60,
    nasWindowEndMinutes: 20 * 60,
  );
  DateTime at(int hour, [int minute = 0]) => DateTime(2026, 1, 5, hour, minute);

  test('the NAS is used inside the window only', () {
    expect(nasAllowedAt(on, at(17, 59)), isFalse);
    expect(nasAllowedAt(on, at(18)), isTrue);
    expect(nasAllowedAt(on, at(20)), isFalse);
  });

  test('without a window, or with preparation off, it is always allowed', () {
    expect(nasAllowedAt(const AppSettings(), at(3)), isTrue);
    expect(
        nasAllowedAt(on.copyWith(smallPhotoPreparation: false), at(3)), isTrue);
  });

  test('a refresh every 24 h happens in each window, once', () {
    final daily = on.copyWith(indexRefreshHours: 24);
    // Read at 18:20 yesterday, the window opens at 18:00.
    expect(
        indexRefreshDue(daily, const Duration(hours: 23, minutes: 40), at(18)),
        isTrue);
    expect(indexRefreshDue(daily, const Duration(hours: 1), at(19)), isFalse);
    expect(indexRefreshDue(daily, const Duration(hours: 40), at(10)), isFalse);
  });

  test('without a window the refresh follows the interval', () {
    const s = AppSettings(indexRefreshHours: 48);
    expect(indexRefreshDue(s, const Duration(hours: 47), at(10)), isFalse);
    expect(indexRefreshDue(s, const Duration(hours: 48), at(10)), isTrue);
  });

  test('screenshots are found by folder and by file name', () {
    expect(isScreenshot(_item('Pixel/Screenshots/2026/a.jpg')), isTrue);
    expect(isScreenshot(_item('screenshots/a.png')), isTrue);
    expect(isScreenshot(_item('Pictures/Screenshot_2026-01-01.png')), isTrue);
    expect(isScreenshot(_item('2025/Urlaub/IMG_1.jpg')), isFalse);
    expect(isScreenshot(_item('2025/Meine Screenshots Party/a.jpg')), isFalse);
  });

  test('the new settings survive a JSON round trip', () {
    final back = AppSettings.fromJson(on
        .copyWith(hideScreenshots: false, nasWindowEndMinutes: 21 * 60)
        .toJson());
    expect(back.hideScreenshots, isFalse);
    expect(back.nasWindowEnabled, isTrue);
    expect(back.nasWindowEndMinutes, 21 * 60);
    expect(AppSettings.fromJson(const {}).hideScreenshots, isTrue);
    expect(AppSettings.fromJson(const {}).nasWindowEnabled, isFalse);
  });
}
