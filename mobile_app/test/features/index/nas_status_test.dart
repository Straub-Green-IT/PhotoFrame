import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/features/index/nas_status.dart';
import 'package:mobile_app/features/settings/domain/app_settings.dart';
import 'package:mobile_app/features/slideshow/domain/rotation_swap.dart';

void main() {
  const base = AppSettings(smallPhotoPreparation: true, cacheLimitBytes: 1000);
  final window = base.copyWith(
      nasWindowEnabled: true,
      nasWindowStartMinutes: 18 * 60,
      nasWindowEndMinutes: 20 * 60);
  DateTime at(int hour) => DateTime(2026, 1, 5, hour);

  test('the NAS is needed until the cache is full', () {
    expect(nasNeed(base, usedBytes: 100, now: at(12)), NasNeed.filling);
    expect(nasNeed(base, usedBytes: 900, now: at(12)), NasNeed.onceADay);
  });

  test('with a window it can be off until the window opens', () {
    expect(
        nasNeed(window, usedBytes: 100, now: at(12)), NasNeed.offUntilWindow);
    expect(nasNeed(window, usedBytes: 100, now: at(19)), NasNeed.filling);
    expect(nasNeed(window, usedBytes: 900, now: at(19)), NasNeed.inWindow);
  });

  test('without preparation it is always needed', () {
    expect(
        nasNeed(base.copyWith(smallPhotoPreparation: false),
            usedBytes: 900, now: at(12)),
        NasNeed.always);
  });

  test('the fill level reaches 100 % when downloading stops', () {
    expect(cacheFillPercent(usedBytes: 450, limitBytes: 1000), 50);
    expect(cacheFillPercent(usedBytes: 899, limitBytes: 1000), 99);
    expect(cacheFillPercent(usedBytes: 900, limitBytes: 1000), 100);
    expect(downloadsAllowed(cachedBytes: 899, limitBytes: 1000), isTrue);
    expect(cacheFillPercent(usedBytes: 990, limitBytes: 1000), 100);
  });

  test('new photos come first, the order within the groups stays', () {
    final now = DateTime(2026, 1, 31);
    final days = [100, 5, 40, 29, 31];
    expect(
      recentFirst<int>(days,
          dateOf: (d) => now.subtract(Duration(days: d)), now: now),
      [5, 29, 100, 40, 31],
    );
  });
}
