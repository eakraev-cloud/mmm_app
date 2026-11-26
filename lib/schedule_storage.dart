import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'schedule.dart';
import 'package:flutter/foundation.dart';

final ValueNotifier<int> scheduleVersionNotifier = ValueNotifier(0);

class ScheduleStorage {
  Future<File> _getScheduleFile() async {
    final directory = await getApplicationDocumentsDirectory();
    return File('${directory.path}/schedule_data.json');
  }

  Future<File> _getScheduleBackupFile() async {
    final directory = await getApplicationDocumentsDirectory();
    return File('${directory.path}/schedule_data.bak.json');
  }

  Future<File> _getGlobalSettingsFile() async {
    final directory = await getApplicationDocumentsDirectory();
    return File('${directory.path}/global_settings.json');
  }

  /// Атомарная запись: сначала во временный файл, затем rename.
  /// Прежняя версия сохраняется как резервная копия.
  Future<bool> saveSchedule(Map<String, dynamic> scheduleData) async {
    try {
      final file = await _getScheduleFile();
      final backup = await _getScheduleBackupFile();
      final jsonString = jsonEncode(scheduleData);

      // Копия текущей версии — до перезаписи
      if (await file.exists()) {
        await file.copy(backup.path);
      }

      final temp = File('${file.path}.tmp');
      await temp.writeAsString(jsonString);
      await temp.rename(file.path); // rename в рамках одной ФС атомарен
      return true;
    } catch (e) {
      debugPrint('ScheduleStorage.saveSchedule error: $e');
      return false;
    }
  }

  /// Очищает график: сохраняет пустой JSON
  Future<bool> clearSchedule() async {
    final emptyData = {
      'startDate': null,
      'shifts': [],
      'cycleLength': 0,
      'totalDays': 0,
    };
    return await saveSchedule(emptyData);
  }

  Future<Schedule?> loadSchedule() async {
    // Сначала основной файл, затем резервная копия
    final schedule = await _tryLoad(_getScheduleFile());
    if (schedule != null) return schedule;

    return _tryLoad(_getScheduleBackupFile());
  }

  Future<Schedule?> _tryLoad(Future<File> fileFuture) async {
    try {
      final file = await fileFuture;
      if (!await file.exists()) return null;
      final contents = await file.readAsString();
      return Schedule.fromJson(jsonDecode(contents));
    } catch (e) {
      debugPrint('ScheduleStorage.load error: $e');
      return null;
    }
  }

  Future<bool> saveGlobalSettings({
    required double nightMultiplier,
    required double hourlyRate,
  }) async {
    try {
      final file = await _getGlobalSettingsFile();
      final data = {
        'nightMultiplier': nightMultiplier,
        'hourlyRate': hourlyRate,
      };
      await file.writeAsString(jsonEncode(data));
      return true;
    } catch (e) {
      debugPrint('ScheduleStorage.saveGlobalSettings error: $e');
      return false;
    }
  }

  Future<Map<String, dynamic>> loadGlobalSettings() async {
    try {
      final file = await _getGlobalSettingsFile();
      if (!await file.exists()) {
        return {};
      }
      final contents = await file.readAsString();
      final jsonData = jsonDecode(contents) as Map<String, dynamic>;
      return jsonData;
    } catch (e) {
      debugPrint('ScheduleStorage.loadGlobalSettings error: $e');
      return {};
    }
  }
}
