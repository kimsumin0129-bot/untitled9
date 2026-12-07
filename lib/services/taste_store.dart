import 'package:shared_preferences/shared_preferences.dart';
import '../models/taste_profile.dart';
import '../state/app_state.dart';

class TasteStore {
  static const _key = 'taste_note';

  static Future<TasteProfile> load() async {
    final prefs = await SharedPreferences.getInstance();
    return TasteProfile(prefs.getString(_key) ?? '');
  }

  static Future<void> save(String note) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, note.trim());
    dataVersion.value++;
  }
}
