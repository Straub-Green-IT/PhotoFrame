import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../sources/state/sources_providers.dart';
import 'small_photo_cache.dart';

/// Count and size of the small-photo cache, per configured source. Scans the
/// cache folder, so it is invalidated after the cache was changed (see the
/// cache settings screen).
final FutureProvider<SmallPhotoCacheUsage> smallPhotoCacheUsageProvider =
    FutureProvider<SmallPhotoCacheUsage>((ref) async {
  final sources = await ref.watch(sourcesProvider.future);
  return ref
      .read(smallPhotoCacheProvider)
      .usage(sources.map((source) => source.id));
});

/// Number of originals currently downloaded into the temp folder (network
/// sources, slideshow with preparation off). They are not part of
/// [smallPhotoCacheUsageProvider], so the start screen would show 0 while the
/// slideshow is downloading. Invalidate it to read the folder again.
final FutureProvider<int> rawDownloadCountProvider =
    FutureProvider.autoDispose<int>((ref) async {
  try {
    var count = 0;
    await for (final e in Directory.systemTemp.list(followLinks: false)) {
      final name = e.path.split(Platform.pathSeparator).last;
      if (e is File &&
          (name.startsWith('nextcloud_') ||
              name.startsWith('smb_') ||
              name.startsWith('immich_'))) {
        count++;
      }
    }
    return count;
  } catch (_) {
    return 0;
  }
});
