import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/meal_record.dart';
import '../state/app_state.dart';

/// SharedPreferences에 식사 기록 저장
class RecordStore {
  static const _key = 'meal_records';

  static Future<List<MealRecord>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_key) ?? [];
    return list
        .map((s) => MealRecord.fromJson(jsonDecode(s) as Map<String, dynamic>))
        .toList();
  }

  static Future<void> _saveAll(List<MealRecord> list) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
        _key, list.map((r) => jsonEncode(r.toJson())).toList());
    dataVersion.value++;
  }

  static Future<void> add(MealRecord r) async {
    final list = await load();
    list.add(r);
    await _saveAll(list);
  }

  static Future<void> update(MealRecord r) async {
    final list = await load();
    final i = list.indexWhere((x) => x.id == r.id);
    if (i >= 0) list[i] = r;
    await _saveAll(list);
  }
}
