import 'dart:io';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:mmm_app/models/work_item.dart';

class JsonFileStorage {
  static final JsonFileStorage _instance = JsonFileStorage._internal();

  /// Публичный статический геттер для доступа к экземпляру
  static JsonFileStorage get instance => _instance;

  factory JsonFileStorage() => _instance;
  JsonFileStorage._internal();

  /// Замок: гарантирует последовательность операций чтения-изменения-записи.
  /// Без него две одновременные записи могут перезатереть данные друг друга.
  Future<void> _lock = Future.value();

  /// Выполняет [body] последовательно, не допуская пересечения операций.
  Future<T> _synchronized<T>(Future<T> Function() body) {
    final result = _lock.then((_) => body());
    _lock = result.then(
      (_) {},
      onError: (_) {}, // замок не «застревает» после ошибки предыдущей операции
    );
    return result;
  }

  /// Получает путь к папке документов приложения
  Future<String> get _localPath async {
    final directory = await getApplicationDocumentsDirectory();
    return directory.path;
  }

  /// Получает объект файла works.json
  Future<File> get _jsonFile async {
    final path = await _localPath;
    return File('$path/works.json');
  }

  /// Атомарная запись: сначала во временный файл, затем переименование.
  /// Если приложение будет убито посреди записи — файл не останется обрезанным.
  Future<void> _writeAtomically(File file, String jsonString) async {
    final tmp = File('${file.path}.tmp');
    await tmp.writeAsString(jsonString, flush: true);
    await tmp.rename(file.path); // переименование на одной ФС атомарно
  }

  /// Изолирует повреждённый файл, чтобы данные не были стёрты вслепую
  /// следующим успешным сохранением.
  Future<void> _quarantineCorruptedFile() async {
    try {
      final file = await _jsonFile;
      if (await file.exists()) {
        await file.rename('${file.path}.corrupt');
      }
    } catch (e) {
      debugPrint(
        'JsonFileStorage: не удалось изолировать повреждённый файл: $e',
      );
    }
  }

  /// Нормализует дату до начала дня (обнуляет часы, минуты, секунды)
  /// Это критически важно, чтобы ключи для одной даты всегда совпадали
  DateTime _normalizeToStartOfDay(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  /// Формирует строковый ключ для даты в формате YYYY-MM-DD
  String _formatDateKey(DateTime date) {
    final d = _normalizeToStartOfDay(date);
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  /// Сохраняет список работ для конкретной даты.
  /// Записывает только данные для этой даты, не затрагивая другие дни.
  Future<bool> saveWorksForDate(DateTime date, List<WorkItem> works) =>
      _synchronized(() => _saveWorksForDateInner(date, works));

  Future<bool> _saveWorksForDateInner(
    DateTime date,
    List<WorkItem> works,
  ) async {
    try {
      final file = await _jsonFile;
      final dateKey = _formatDateKey(date);

      // 1. Загружаем существующие данные
      Map<String, List<Map<String, dynamic>>> existingData = {};

      if (await file.exists()) {
        final contents = await file.readAsString();
        if (contents.isNotEmpty) {
          final decoded = jsonDecode(contents);
          if (decoded is Map<String, dynamic>) {
            decoded.forEach((key, value) {
              if (value is List<dynamic>) {
                existingData[key] = value
                    .whereType<Map<String, dynamic>>()
                    .toList();
              }
            });
          }
        }
      }

      // 2. Обновляем данные ТОЛЬКО для текущей даты.
      // Пустой список удаляет запись для этой даты.
      existingData[dateKey] = works.map((w) => w.toMap()).toList();

      // 3. Записываем всё обратно атомарно
      final jsonString = jsonEncode(existingData);
      await _writeAtomically(file, jsonString);

      return true;
    } catch (e) {
      debugPrint('JsonFileStorage: ошибка сохранения за $date: $e');
      return false;
    }
  }

  /// Загружает работы для конкретной даты
  Future<List<WorkItem>> loadWorksForDate(DateTime date) =>
      _synchronized(() => _loadWorksForDateInner(date));

  Future<List<WorkItem>> _loadWorksForDateInner(DateTime date) async {
    try {
      final file = await _jsonFile;

      // Если файла нет — возвращаем пустой список
      if (!await file.exists()) {
        return [];
      }

      final contents = await file.readAsString();
      if (contents.isEmpty) return [];

      final decoded = jsonDecode(contents);
      if (decoded is! Map<String, dynamic>) {
        await _quarantineCorruptedFile();
        return [];
      }

      final dateKey = _formatDateKey(date);

      // Если ключа нет для этой даты — возвращаем пустой список
      if (!decoded.containsKey(dateKey)) {
        return [];
      }

      final dynamic worksJson = decoded[dateKey];

      if (worksJson is! List<dynamic>) {
        return [];
      }

      return worksJson
          .whereType<Map<String, dynamic>>()
          .map((json) => WorkItem.fromMap(json))
          .toList();
    } catch (e) {
      debugPrint('JsonFileStorage: ошибка чтения за $date: $e');
      await _quarantineCorruptedFile();
      return [];
    }
  }

  /// Группирует все работы по датам и сохраняет их (используется редко,
  /// например, при миграции). Пишет файл один раз, а не по разу на дату.
  /// Для повседневной работы в карточке дня используйте saveWorksForDate.
  Future<bool> saveData(List<WorkItem> works) =>
      _synchronized(() => _saveDataInner(works));

  Future<bool> _saveDataInner(List<WorkItem> works) async {
    try {
      final file = await _jsonFile;

      final Map<String, List<Map<String, dynamic>>> grouped = {};

      for (final work in works) {
        // Нормализуем дату при группировке
        final key = _formatDateKey(work.date);
        (grouped[key] ??= []).add(work.toMap());
      }

      final jsonString = jsonEncode(grouped);
      await _writeAtomically(file, jsonString);

      return true;
    } catch (e) {
      debugPrint('JsonFileStorage: ошибка массового сохранения: $e');
      return false;
    }
  }

  /// Загружает ВСЕ работы из файла
  Future<List<WorkItem>> loadData() => _synchronized(() => _loadDataInner());

  Future<List<WorkItem>> _loadDataInner() async {
    try {
      final file = await _jsonFile;
      if (!await file.exists()) return [];

      final contents = await file.readAsString();
      if (contents.isEmpty) return [];

      final decoded = jsonDecode(contents);
      if (decoded is! Map<String, dynamic>) {
        await _quarantineCorruptedFile();
        return [];
      }

      final List<WorkItem> allWorks = [];

      decoded.forEach((dateKey, worksJson) {
        if (worksJson is List<dynamic>) {
          for (final json in worksJson) {
            if (json is Map<String, dynamic>) {
              allWorks.add(WorkItem.fromMap(json));
            } else {
              debugPrint(
                'JsonFileStorage: битая запись в $dateKey пропущена: $json',
              );
            }
          }
        }
      });

      return allWorks;
    } catch (e) {
      debugPrint('JsonFileStorage: ошибка чтения works.json: $e');
      await _quarantineCorruptedFile();
      return [];
    }
  }

  /// Получает работы за период
  Future<List<WorkItem>> getWorksForPeriod(
    DateTime startDate,
    DateTime endDate,
  ) async {
    final allWorks = await loadData();

    // Нормализуем границы периода
    final start = _normalizeToStartOfDay(startDate);
    final end = _normalizeToStartOfDay(endDate);

    return allWorks.where((work) {
      final workDate = _normalizeToStartOfDay(work.date);
      return !workDate.isBefore(start) && !workDate.isAfter(end);
    }).toList();
  }

  /// Считает общую сумму за период
  Future<double> getTotalForPeriod(DateTime startDate, DateTime endDate) async {
    final works = await getWorksForPeriod(startDate, endDate);
    double total = 0.0;
    for (final work in works) {
      total += work.total;
    }
    return total;
  }
}
