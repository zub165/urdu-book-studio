import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/book.dart';

/// Stores the whole library as one JSON document. Works on Android, web,
/// and desktop. For very large libraries, move to one file per book later.
class BookRepository {
  static const _key = 'urdu_book_studio.books.v1';

  Future<List<Book>> loadAll() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list.map((e) => Book.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// Removes every book and app preference stored on this device. The web
  /// paywall unlock is kept so a paid browser stays unlocked.
  Future<void> deleteAllLocalData() async {
    final prefs = await SharedPreferences.getInstance();
    for (final key in prefs.getKeys().toList()) {
      if (key.startsWith('urdu_book_studio.')) await prefs.remove(key);
    }
  }

  Future<void> saveAll(List<Book> books) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(books.map((b) => b.toJson()).toList());
    await prefs.setString(_key, encoded);
  }
}
