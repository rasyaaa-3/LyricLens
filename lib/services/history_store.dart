import 'package:shared_preferences/shared_preferences.dart';

/// Riwayat pencarian (maks 10) di SharedPreferences.
class HistoryStore {
  static const _key = 'search_history';
  static const _max = 10;

  static Future<List<String>> load() async {
    final p = await SharedPreferences.getInstance();
    return List<String>.from(p.getStringList(_key) ?? []);
  }

  static Future<List<String>> add(String query) async {
    final p = await SharedPreferences.getInstance();
    final list = List<String>.from(p.getStringList(_key) ?? []);
    list.removeWhere((e) => e.toLowerCase() == query.toLowerCase());
    list.insert(0, query);
    if (list.length > _max) list.removeRange(_max, list.length);
    await p.setStringList(_key, list);
    return list;
  }

  static Future<List<String>> remove(String query) async {
    final p = await SharedPreferences.getInstance();
    final list = List<String>.from(p.getStringList(_key) ?? [])..remove(query);
    await p.setStringList(_key, list);
    return list;
  }

  static Future<void> clear() async {
    final p = await SharedPreferences.getInstance();
    await p.remove(_key);
  }
}
