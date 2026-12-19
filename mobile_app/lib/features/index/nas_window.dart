import '../../services/ambient/ambient_dim_controller.dart';
import '../settings/domain/app_settings.dart';
import '../sources/domain/photo_item.dart';

/// Copies that are prepared even outside the NAS window, so that a frame that
/// was just set up has something to show.
const int minCopiesOutsideWindow = 50;

/// Whether the app may use network sources at [now] (crawl, download, daily
/// swap). Always `true` while the window is off, and while preparation is off:
/// the originals are then read from the source all the time.
bool nasAllowedAt(AppSettings settings, DateTime now) =>
    !settings.nasWindowEnabled ||
    !settings.preparationEnabled ||
    isWithinDimWindow(
      now,
      startMinutes: settings.nasWindowStartMinutes,
      endMinutes: settings.nasWindowEndMinutes,
    );

/// Whether the folders of the sources should be read again. [age] is the age of
/// the saved index.
///
/// With a window the refresh may come up to half a day early: the index is
/// saved some minutes into the window, and the next window would otherwise
/// always start a little too soon for it.
bool indexRefreshDue(AppSettings settings, Duration age, DateTime now) {
  final hours = Duration(hours: settings.indexRefreshHours);
  if (!settings.nasWindowEnabled || !settings.preparationEnabled) {
    return age >= hours;
  }
  return nasAllowedAt(settings, now) &&
      age >= hours - const Duration(hours: 12) &&
      age >= const Duration(hours: 12);
}

final RegExp _screenshotFolder =
    RegExp(r'(^|/)(screenshots?|bildschirmfotos?)/', caseSensitive: false);
final RegExp _screenshotName =
    RegExp(r'^(screenshot|bildschirmfoto)', caseSensitive: false);

/// Whether [item] is a screenshot, judged by its folder or file name.
bool isScreenshot(PhotoItem item) =>
    _screenshotFolder.hasMatch(item.id.replaceAll(r'\', '/')) ||
    _screenshotName.hasMatch(item.name);
