import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/store_feedback.dart';
import '../state/app_state.dart';
import '../utils/format.dart';

class FeedbackStore {
  static const _key = 'store_feedbacks';

  static Future<List<StoreFeedback>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_key) ?? [];
    return list
        .map((s) =>
        StoreFeedback.fromJson(jsonDecode(s) as Map<String, dynamic>))
        .toList();
  }

  static Future<void> _saveAll(List<StoreFeedback> list) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
        _key, list.map((f) => jsonEncode(f.toJson())).toList());
    dataVersion.value++;
  }

  static Future<void> add(StoreFeedback f) async {
    final list = await load();
    list.add(f);
    await _saveAll(list);
  }

  static Future<void> delete(String id) async {
    final list = await load();
    list.removeWhere((f) => f.id == id);
    await _saveAll(list);
  }

  /// 특정 가게의 피드백만 (오래된 것 → 최신 순)
  static Future<List<StoreFeedback>> forStore(String storeName) async {
    final key = storeKey(storeName);
    if (key.isEmpty) return [];
    final all = await load();
    return all.where((f) => storeKey(f.storeName) == key).toList();
  }
}
