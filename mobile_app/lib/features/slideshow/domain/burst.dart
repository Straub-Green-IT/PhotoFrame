import '../../sources/domain/photo_item.dart';

/// Photos taken within this time in the same folder count as one series.
const Duration burstGap = Duration(minutes: 3);

/// How many of the last shown photos a new one is compared with.
const int burstHistory = 4;

final RegExp _stamp = RegExp(r'(20\d\d)(\d\d)(\d\d)[_-]?(\d\d)(\d\d)(\d\d)');

/// When [item] was taken: the EXIF time, else the time in the file name
/// (`PXL_20250219_184427610.jpg`, `IMG_20250619_101530.jpg`). `null` when
/// neither is known; the file date is not used, a copy of a whole folder gives
/// all its photos the same one.
DateTime? takenTime(PhotoItem item) {
  final exif = item.takenAt;
  if (exif != null) return exif;
  final m = _stamp.firstMatch(item.name);
  if (m == null) return null;
  final p = [for (var i = 1; i <= 6; i++) int.parse(m[i]!)];
  if (p[1] < 1 || p[1] > 12 || p[2] < 1 || p[2] > 31 || p[3] > 23) return null;
  return DateTime(p[0], p[1], p[2], p[3], p[4], p[5]);
}

/// Whether [a] and [b] belong to the same series: one folder, a few minutes
/// apart.
bool sameBurst(PhotoItem a, PhotoItem b) {
  if (a.sourceId != b.sourceId || a.folderId != b.folderId) return false;
  final ta = takenTime(a), tb = takenTime(b);
  return ta != null && tb != null && ta.difference(tb).abs() < burstGap;
}
