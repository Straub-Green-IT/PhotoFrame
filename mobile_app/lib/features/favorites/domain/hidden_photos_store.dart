import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Photos the user chose to never see again (stable ids, see `MediaStableId`).
/// Kept like the favorites in `shared_preferences`.
class HiddenPhotosStore extends ChangeNotifier {
  HiddenPhotosStore({SharedPreferences? prefs}) : _injectedPrefs = prefs;

  static const String _storageKey = 'hidden.itemIds.v1';

  final SharedPreferences? _injectedPrefs;
  SharedPreferences? _prefs;
  Set<String> _ids = <String>{};

  Set<String> get ids => Set.unmodifiable(_ids);
  int get count => _ids.length;
  bool isHidden(String id) => _ids.contains(id);

  Future<SharedPreferences> _resolve() async =>
      _prefs ??= _injectedPrefs ?? await SharedPreferences.getInstance();

  Future<void> load() async {
    final raw = (await _resolve()).getString(_storageKey);
    if (raw != null) {
      try {
        _ids = (jsonDecode(raw) as List<dynamic>).map((e) => '$e').toSet();
      } on FormatException {
        _ids = <String>{};
      }
    }
    notifyListeners();
  }

  Future<void> hide(String id) async {
    if (_ids.add(id)) await _save();
  }

  Future<void> show(String id) async {
    if (_ids.remove(id)) await _save();
  }

  Future<void> showAll() async {
    if (_ids.isEmpty) return;
    _ids = <String>{};
    await _save();
  }

  Future<void> _save() async {
    notifyListeners();
    await (await _resolve()).setString(_storageKey, jsonEncode(_ids.toList()));
  }
}
