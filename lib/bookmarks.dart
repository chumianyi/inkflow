import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class BookmarkStore extends ChangeNotifier {
  Map<String, List<int>> _bookmarks = {};

  static const _kKey = 'inkflow_bookmarks_v1';

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final data = jsonDecode(raw) as Map<String, dynamic>;
        _bookmarks = data.map(
          (k, v) => MapEntry(k, (v as List<dynamic>).map((e) => e as int).toList()),
        );
      } catch (_) {
        _bookmarks = {};
      }
    }
    notifyListeners();
  }

  List<int> forNote(String noteId) =>
      List.unmodifiable(_bookmarks[noteId] ?? const []);

  bool isBookmarked(String noteId, int page) =>
      (_bookmarks[noteId] ?? const []).contains(page);

  Future<void> toggle(String noteId, int page) async {
    final list = List<int>.from(_bookmarks[noteId] ?? const []);
    if (list.contains(page)) {
      list.remove(page);
    } else {
      list.add(page);
      list.sort();
    }
    _bookmarks[noteId] = list;
    notifyListeners();
    await _save();
  }

  Future<void> remove(String noteId, int page) async {
    final list = List<int>.from(_bookmarks[noteId] ?? const []);
    list.remove(page);
    _bookmarks[noteId] = list;
    notifyListeners();
    await _save();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kKey, jsonEncode(_bookmarks));
  }
}
