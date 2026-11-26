import 'shift_settings.dart';
import 'actual_day_time.dart'; // предполагаемый файл с классом ActualDayTime

class FullScheduleSettings {
  final List<ShiftSettings> shiftSettings;
  final ScheduleStructure scheduleStructure;
  final Map<DateTime, ActualDayTime> actualDayTimes;
  final List<DateTime> holidays;
  final double globalHourlyRate;
  final double globalNightMultiplier;

  FullScheduleSettings({
    required this.shiftSettings,
    required this.scheduleStructure,
    required this.actualDayTimes,
    required this.holidays,
    required this.globalHourlyRate,
    required this.globalNightMultiplier,
  });

  /// Преобразует объект в JSON-формат для сохранения
  Map<String, dynamic> toJson() {
    final serializedActualDayTimes = <String, dynamic>{};
    actualDayTimes.forEach((date, actualTime) {
      serializedActualDayTimes[date.toIso8601String()] = actualTime.toJson();
    });

    return {
      'shiftSettings': shiftSettings.map((s) => s.toJson()).toList(),
      'scheduleStructure': scheduleStructure.toJson(),
      'actualDayTimes': serializedActualDayTimes,
      'holidays': holidays.map((date) => date.toIso8601String()).toList(),
      'globalHourlyRate': globalHourlyRate,
      'globalNightMultiplier': globalNightMultiplier,
    };
  }

  /// Создаёт объект из JSON-данных
  factory FullScheduleSettings.fromJson(Map<String, dynamic> json) {
    // Преобразуем actualDayTimes: Map<String, dynamic> → Map<DateTime, ActualDayTime>
    final Map<String, dynamic> rawActualDayTimes =
        json['actualDayTimes'] as Map<String, dynamic>? ?? {};
    final Map<DateTime, ActualDayTime> parsedActualDayTimes =
        _parseActualDayTimesMap(rawActualDayTimes);

    // Преобразуем holidays: List<String> → List<DateTime>
    final List<dynamic> rawHolidays = json['holidays'] as List<dynamic>? ?? [];
    final List<DateTime> parsedHolidays = rawHolidays
        .map((dateStr) => _safeParseDateTime(dateStr.toString()))
        .where((date) => date != null)
        .cast<DateTime>()
        .toList();

    return FullScheduleSettings(
      shiftSettings: (json['shiftSettings'] as List)
          .map((s) => ShiftSettings.fromJson(s as Map<String, dynamic>))
          .toList(),
      scheduleStructure: ScheduleStructure.fromJson(
        json['scheduleStructure'] as Map<String, dynamic>,
      ),
      actualDayTimes: parsedActualDayTimes,
      holidays: parsedHolidays,
      globalHourlyRate: (json['globalHourlyRate'] as num?)?.toDouble() ?? 0.0,
      globalNightMultiplier:
          (json['globalNightMultiplier'] as num?)?.toDouble() ?? 1.5,
    );
  }
}

/// Вспомогательная функция для безопасного парсинга DateTime
DateTime? _safeParseDateTime(String dateString) {
  try {
    return DateTime.parse(dateString);
  } catch (e) {
    return null;
  }
}

// ignore: unintended_html_in_doc_comment
/// Вспомогательная функция для преобразования Map<String, dynamic> в Map<DateTime, ActualDayTime>
Map<DateTime, ActualDayTime> _parseActualDayTimesMap(
  Map<String, dynamic> jsonMap,
) {
  final result = <DateTime, ActualDayTime>{};
  jsonMap.forEach((dateStr, actualTimeJson) {
    try {
      final date = _safeParseDateTime(dateStr);
      if (date != null) {
        final actualTime = ActualDayTime.fromJson(
          actualTimeJson as Map<String, dynamic>,
        );
        result[date] = actualTime;
      }
      // ignore: empty_catches
    } catch (e) {}
  });
  return result;
}
