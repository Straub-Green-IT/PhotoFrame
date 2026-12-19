import '../settings/domain/app_settings.dart';
import '../slideshow/domain/rotation_swap.dart';
import 'nas_window.dart';

/// What the user can do with the NAS right now.
enum NasNeed {
  /// Preparation is off: every photo comes from the NAS.
  always,

  /// The cache is still being filled.
  filling,

  /// Inside the time window: new photos and folders are loaded.
  inWindow,

  /// Not needed until the window opens.
  offUntilWindow,

  /// Cache full, no window: needed once a day for new photos.
  onceADay,
}

/// How full the cache is, in percent of the share that gets filled
/// ([cacheFullShare] of the limit). 100 means nothing more is downloaded.
int cacheFillPercent({required int usedBytes, required int limitBytes}) =>
    limitBytes <= 0
        ? 100
        : (usedBytes * 100 / (limitBytes * cacheFullShare))
            .floor()
            .clamp(0, 100);

NasNeed nasNeed(AppSettings settings,
    {required int usedBytes, required DateTime now}) {
  if (!settings.preparationEnabled) return NasNeed.always;
  if (!nasAllowedAt(settings, now)) return NasNeed.offUntilWindow;
  if (downloadsAllowed(
      cachedBytes: usedBytes, limitBytes: settings.cacheLimitBytes)) {
    return NasNeed.filling;
  }
  return settings.nasWindowEnabled ? NasNeed.inWindow : NasNeed.onceADay;
}
