import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/full_schedule_settings.dart'; // обязательно указать правильный путь

class ShiftSettingsStorage {
  static const String _settingsKey = 'full_cyclic_shift_settings';

  Future<void> saveFullScheduleSettings(FullScheduleSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = jsonEncode(settings.toJson());
    await prefs.setString(_settingsKey, jsonString);
  }

  Future<FullScheduleSettings?> loadFullScheduleSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_settingsKey);
    if (jsonString == null) {
      return null;
    }
    final jsonMap = jsonDecode(jsonString) as Map<String, dynamic>;
    return FullScheduleSettings.fromJson(jsonMap);
  }

  Future<void> clearFullScheduleSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_settingsKey);
  }
}
