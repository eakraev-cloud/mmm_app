import 'package:flutter/material.dart';
import 'shift.dart';
import 'models/actual_day_time.dart';

class Schedule {
  DateTime? startDate;
  List<Shift> shifts;
  int totalDays;

  Map<DateTime, ActualDayTime>? actualDayTimes;

  // --- ГЛОБАЛЬНЫЕ НАСТРОЙКИ ---
  double? globalHourlyRate; // Тариф в исходной валюте (USD, EUR, RUB...)
  double? globalNightMultiplier;
  double? globalOvertimeMultiplier;
  double globalExchangeRateToRub = 1.0; // Курс валюты к рублю на момент ввода

  final Map<int, double> _shiftHourlyRates = {};
  final Map<int, double> _nightHoursMultipliers = {};

  Map<int, Color> shiftColors = {};

  // --- ВАЛЮТА: ДОБАВЛЕНО ---
  String currencySymbol; // Например: '₽', '$', '€'
  String currencyCode = 'RUB';

  Schedule({
    this.startDate,
    List<Shift>? shifts,
    this.totalDays = 0,
    this.actualDayTimes,
    this.globalHourlyRate,
    this.globalNightMultiplier,
    this.globalOvertimeMultiplier,
    this.globalExchangeRateToRub = 1.0,
    this.currencySymbol = '₽',
    this.currencyCode = 'RUB',
  }) : shifts = shifts ?? <Shift>[];

  // --- ГЕТТЕРЫ И СЕТТЕРЫ ---
  double? getShiftHourlyRate(int type) => _shiftHourlyRates[type];
  void setShiftHourlyRate(int type, double rate) {
    _shiftHourlyRates[type] = rate;
  }

  double? getNightHoursMultiplier(int type) => _nightHoursMultipliers[type];
  void setNightHoursMultiplier(int type, double multiplier) {
    _nightHoursMultipliers[type] = multiplier;
  }

  // --- СЕРИАЛИЗАЦИЯ ---
  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{
      'startDate': startDate?.toIso8601String(),
      'shifts': shifts.map((s) => {...s.toJson(), 'count': s.count}).toList(),
      'totalDays': totalDays,
      'shiftColors': shiftColors.map(
        // ignore: deprecated_member_use
        (key, color) => MapEntry(key.toString(), color.value.toString()),
      ),
      'shiftHourlyRates': _shiftHourlyRates.map(
        (key, rate) => MapEntry(key.toString(), rate),
      ),
      'nightHoursMultipliers': _nightHoursMultipliers.map(
        (key, multiplier) => MapEntry(key.toString(), multiplier),
      ),
      'globalSettings': {
        'hourlyRate': globalHourlyRate,
        'nightMultiplier': globalNightMultiplier,
        'overtimeMultiplier': globalOvertimeMultiplier,
        'exchangeRateToRub': globalExchangeRateToRub,
        'currencyCode': currencyCode,
      },
      if (actualDayTimes != null)
        'actualDayTimes': _serializeActualDayTimes(actualDayTimes!),
    };

    return data;
  }

  static Map<String, dynamic> _serializeActualDayTimes(
    Map<DateTime, ActualDayTime> times,
  ) {
    return times.map<String, dynamic>(
      (date, time) => MapEntry(date.toIso8601String(), time.toJson()),
    );
  }

  static Map<DateTime, ActualDayTime> _deserializeActualDayTimes(
    Map<String, dynamic> data,
  ) {
    return data.map<DateTime, ActualDayTime>(
      (key, value) =>
          MapEntry(DateTime.parse(key), ActualDayTime.fromJson(value)),
    );
  }

  static Schedule fromJson(Map<String, dynamic> json) {
    final schedule = Schedule()
      ..startDate = json['startDate'] != null
          ? DateTime.parse(json['startDate'] as String)
          : null
      ..shifts = ((json['shifts'] as List?) ?? const []).map((j) {
        final shift = Shift.fromJson(j as Map<String, dynamic>);
        if (j.containsKey('count')) {
          shift.count = (j['count'] as num).toInt();
        }
        return shift;
      }).toList()
      ..totalDays = (json['totalDays'] as num?)?.toInt() ?? 0
      ..shiftColors = ((json['shiftColors'] as Map?) ?? const {}).entries.fold(
        <int, Color>{},
        (acc, e) {
          final key = int.tryParse(e.key.toString());
          final value = int.tryParse(e.value?.toString() ?? '');
          if (key != null && value != null) acc[key] = Color(value);
          return acc;
        },
      );

    // Читаем сохранённые тарифы и ночные коэффициенты по типам смен
    final hourlyRates = json['shiftHourlyRates'] as Map?;
    if (hourlyRates != null) {
      hourlyRates.forEach((k, v) {
        final type = int.tryParse(k.toString());
        final rate = (v as num?)?.toDouble();
        if (type != null && rate != null) {
          schedule._shiftHourlyRates[type] = rate;
        }
      });
    }

    final nightMultipliers = json['nightHoursMultipliers'] as Map?;
    if (nightMultipliers != null) {
      nightMultipliers.forEach((k, v) {
        final type = int.tryParse(k.toString());
        final mult = (v as num?)?.toDouble();
        if (type != null && mult != null) {
          schedule._nightHoursMultipliers[type] = mult;
        }
      });
    }

    final settings = json['globalSettings'] as Map?;
    if (settings != null) {
      // num?.toDouble() — безопасно и для целых (350), и для дробных (350.5).
      // Прямое `as double?` падает на целых числах из JSON.
      schedule.globalHourlyRate = (settings['hourlyRate'] as num?)?.toDouble();
      schedule.globalNightMultiplier = (settings['nightMultiplier'] as num?)
          ?.toDouble();
      schedule.globalOvertimeMultiplier =
          (settings['overtimeMultiplier'] as num?)?.toDouble();
      schedule.globalExchangeRateToRub =
          (settings['exchangeRateToRub'] as num?)?.toDouble() ?? 1.0;

      if (settings.containsKey('currencyCode') &&
          settings['currencyCode'] is String) {
        schedule.currencyCode = settings['currencyCode'] as String;
      }
      // Символ восстанавливаем из кода валюты — в JSON его не сохраняем
      schedule.currencySymbol = getCurrencySymbol(schedule.currencyCode);
    }

    if (json.containsKey('actualDayTimes')) {
      schedule.actualDayTimes = _deserializeActualDayTimes(
        json['actualDayTimes'] as Map<String, dynamic>,
      );
    }

    return schedule;
  }

  Shift? getShiftForDate(DateTime date) {
    if (startDate == null || shifts.isEmpty) return null;

    final daysDiff = date.difference(startDate!).inDays;
    if (daysDiff < 0) return null;

    int positionCounter = 0;
    for (final shift in shifts) {
      final shiftLength = shift.count;
      if (positionCounter <= daysDiff &&
          daysDiff < positionCounter + shiftLength) {
        return shift;
      }
      positionCounter += shiftLength;
    }
    return null;
  }

  void updateTotalDays() {
    totalDays = shifts.fold(0, (sum, shift) => sum + shift.count);
  }

  void setShiftColor(int type, Color color) {
    shiftColors[type] = color;
  }

  Color getShiftColor(int type) {
    return shiftColors[type] ?? _getDefaultShiftColor(type);
  }

  Color _getDefaultShiftColor(int type) {
    const colors = [
      Colors.blue,
      Colors.green,
      Colors.orange,
      Colors.purple,
      Colors.pink,
      Colors.teal,
    ];
    if (type < 1 || type > colors.length) return Colors.grey;
    return colors[type - 1];
  }

  DateTime? undoLastAction() {
    if (shifts.isEmpty) return null;

    final lastShift = shifts.last;

    if (lastShift.count > 1) {
      lastShift.count--;
      totalDays--;
      return startDate!.add(Duration(days: totalDays));
    } else {
      shifts.removeLast();
      totalDays--;

      if (totalDays == 0) {
        startDate = null;
        return null;
      } else {
        return startDate!.add(Duration(days: totalDays));
      }
    }
  }

  int getWorkShiftCount() {
    return shifts.where((shift) => shift.type != 0).length;
  }

  int getTotalWorkMinutes() {
    int total = 0;
    for (final shift in shifts) {
      if (shift.type != 0) {
        total += shift.getWorkMinutes() * shift.count;
      }
    }
    return total;
  }

  String _formatMinutesToHours(int totalMinutes) {
    final hours = totalMinutes ~/ 60;
    final minutes = totalMinutes % 60;
    return '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}';
  }

  Map<int, String> getWorkHoursPerShiftFormatted() {
    final Map<int, int> minutesPerShift = {};
    for (final shift in shifts) {
      if (shift.type != 0) {
        final minutes = shift.getWorkMinutes();
        minutesPerShift[shift.type] =
            (minutesPerShift[shift.type] ?? 0) + minutes * shift.count;
      }
    }

    final Map<int, String> formatted = {};
    minutesPerShift.forEach((type, totalMinutes) {
      formatted[type] = _formatMinutesToHours(totalMinutes);
    });

    return formatted;
  }

  String getTotalWorkHoursForMonthFormatted(DateTime month) {
    final hoursPerShift = getWorkHoursPerShiftForMonth(month);

    if (hoursPerShift.isEmpty) return '00:00';

    final List<String> parts = [];
    int totalMinutes = 0;

    for (var entry in hoursPerShift.entries) {
      final totalMinutesForType = entry.value;
      totalMinutes += totalMinutesForType;
      parts.add(_formatMinutesToHours(totalMinutesForType));
    }

    final totalFormatted = _formatMinutesToHours(totalMinutes);
    return '${parts.join('+')}=$totalFormatted';
  }

  String formatTotalWorkHours() {
    final totalMinutes = getTotalWorkMinutes();
    return _formatMinutesToHours(totalMinutes);
  }

  int getTotalNightWorkMinutes() {
    int total = 0;
    for (final shift in shifts) {
      if (shift.type != 0) {
        total += shift.getNightWorkMinutes() * shift.count;
      }
    }
    return total;
  }

  String getNightHoursForMonthFormatted(DateTime month) {
    final nightMinutesPerShift = getNightHoursPerShiftForMonth(month);

    if (nightMinutesPerShift.isEmpty) return '(00:00)';

    int totalNightMinutes = 0;
    for (final minutes in nightMinutesPerShift.values) {
      totalNightMinutes += minutes;
    }

    final formatted = _formatMinutesToHours(totalNightMinutes);
    return '($formatted)';
  }

  Map<int, int> getWorkHoursPerShiftForMonth(DateTime month) {
    if (startDate == null || shifts.isEmpty || totalDays <= 0) return {};

    final firstDayOfMonth = DateTime(month.year, month.month, 1);
    final lastDayOfMonth = DateTime(month.year, month.month + 1, 0);

    final Map<int, int> minutesPerShift = {};

    for (
      DateTime day = firstDayOfMonth;
      !day.isAfter(lastDayOfMonth);
      day = day.add(const Duration(days: 1))
    ) {
      final daysFromStart = day.difference(startDate!).inDays;

      // Дни до начала графика не входят в расчёт
      if (daysFromStart < 0) continue;

      final cyclePosition = daysFromStart % totalDays;

      int positionCounter = 0;
      Shift? shiftForDay;

      for (final shift in shifts) {
        if (positionCounter <= cyclePosition &&
            cyclePosition < positionCounter + shift.count) {
          shiftForDay = shift;
          break;
        }
        positionCounter += shift.count;
      }

      if (shiftForDay != null && shiftForDay.type != 0) {
        final minutes = shiftForDay.getWorkMinutes();
        minutesPerShift[shiftForDay.type] =
            (minutesPerShift[shiftForDay.type] ?? 0) + minutes;
      }
    }

    return minutesPerShift;
  }

  Map<int, int> getNightHoursPerShiftForMonth(DateTime month) {
    if (startDate == null || shifts.isEmpty || totalDays <= 0) return {};

    final firstDayOfMonth = DateTime(month.year, month.month, 1);
    final lastDayOfMonth = DateTime(month.year, month.month + 1, 0);

    final Map<int, int> nightMinutesPerShift = {};

    for (
      DateTime day = firstDayOfMonth;
      !day.isAfter(lastDayOfMonth);
      day = day.add(const Duration(days: 1))
    ) {
      final daysFromStart = day.difference(startDate!).inDays;

      if (daysFromStart < 0) continue;

      final cyclePosition = daysFromStart % totalDays;

      int positionCounter = 0;
      Shift? shiftForDay;

      for (final shift in shifts) {
        if (positionCounter <= cyclePosition &&
            cyclePosition < positionCounter + shift.count) {
          shiftForDay = shift;
          break;
        }
        positionCounter += shift.count;
      }

      if (shiftForDay != null && shiftForDay.type != 0) {
        final minutes = shiftForDay.getNightWorkMinutes();
        nightMinutesPerShift[shiftForDay.type] =
            (nightMinutesPerShift[shiftForDay.type] ?? 0) + minutes;
      }
    }

    return nightMinutesPerShift;
  }

  static String getCurrencySymbol(String? code) {
    if (code == null) return '₽';
    final c = code.trim().toUpperCase();
    switch (c) {
      case 'RUB':
        return '₽';
      case 'USD':
        return '\$';
      case 'EUR':
        return '€';
      default:
        return c;
    }
  }
}
