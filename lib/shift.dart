import 'package:flutter/material.dart';
import 'dart:math' as math;

extension TimeOfDayCustomFormat on TimeOfDay {
  String toCustomString() {
    return '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
  }
}

class Shift {
  int type;
  Color color;
  int count;
  TimeOfDay? startTime;
  TimeOfDay? endTime;
  TimeOfDay? breakStart;
  TimeOfDay? breakEnd;
  double hourlyRate;

  // Все поля уведомлений — nullable, по умолчанию null (ничего не задано)
  int? startNotificationMinutes;
  int? endNotificationMinutes;
  int? breakStartNotificationMinutes;
  int? breakEndNotificationMinutes;
  bool isAlarmEnabled;

  Shift(
    this.type,
    this.color, [
    this.count = 1,
    this.startTime,
    this.endTime,
    this.breakStart,
    this.breakEnd,
    this.hourlyRate = 0.0,
    // УБРАЛИ явное присваивание 0 — теперь по умолчанию будет null
    this.startNotificationMinutes,
    this.endNotificationMinutes,
    this.breakStartNotificationMinutes,
    this.breakEndNotificationMinutes,
    this.isAlarmEnabled = false,
  ]);

  Map<String, dynamic> toJson() {
    return {
      'type': type,
      'count': count, // ✅ добавлено — теперь число смен сохраняется
      'color': {
        // ignore: deprecated_member_use
        'r': color.red,
        // ignore: deprecated_member_use
        'g': color.green,
        // ignore: deprecated_member_use
        'b': color.blue,
        // ignore: deprecated_member_use
        'a': color.alpha,
      },
      'startTime': startTime?.toCustomString(),
      'endTime': endTime?.toCustomString(),
      'breakStart': breakStart?.toCustomString(),
      'breakEnd': breakEnd?.toCustomString(),
      'startNotificationMinutes': startNotificationMinutes,
      'endNotificationMinutes': endNotificationMinutes,
      'breakStartNotificationMinutes': breakStartNotificationMinutes,
      'breakEndNotificationMinutes': breakEndNotificationMinutes,
      'isAlarmEnabled': isAlarmEnabled,
      'hourlyRate': hourlyRate,
    };
  }

  static Shift fromJson(Map<String, dynamic> json) {
    final colorData = json['color'] as Map<String, dynamic>? ?? {};

    // Создаём базовый объект Shift
    final shift = Shift(
      json['type'] as int? ?? 0,
      Color.fromARGB(
        (colorData['a'] ?? 255).toInt(),
        (colorData['r'] ?? 0).toInt(),
        (colorData['g'] ?? 0).toInt(),
        (colorData['b'] ?? 0).toInt(),
      ),
      json['count'] as int? ?? 1,
    );

    // Тариф: если нет или null — ставим 0.0, иначе приводим к double
    shift.hourlyRate = (json['hourlyRate'] as num?)?.toDouble() ?? 0.0;

    // Время: только если есть в JSON, иначе остаётся null (как в конструкторе)
    if (json.containsKey('startTime')) {
      shift.startTime = _timeOfDayFromString(json['startTime'] as String?);
    }
    if (json.containsKey('endTime')) {
      shift.endTime = _timeOfDayFromString(json['endTime'] as String?);
    }
    if (json.containsKey('breakStart')) {
      shift.breakStart = _timeOfDayFromString(json['breakStart'] as String?);
    }
    if (json.containsKey('breakEnd')) {
      shift.breakEnd = _timeOfDayFromString(json['breakEnd'] as String?);
    }

    // Уведомления: оставляем как есть (может быть null или int)
    shift.startNotificationMinutes = json['startNotificationMinutes'] as int?;
    shift.endNotificationMinutes = json['endNotificationMinutes'] as int?;
    shift.breakStartNotificationMinutes =
        json['breakStartNotificationMinutes'] as int?;
    shift.breakEndNotificationMinutes =
        json['breakEndNotificationMinutes'] as int?;

    shift.isAlarmEnabled = json['isAlarmEnabled'] ?? false;

    return shift;
  }

  /// Расчёт рабочих часов для одной смены (в минутах)
  /// Перерыв вычитается только в той части, которая попадает в смену.
  int getWorkMinutes() {
    if (type == 0 || startTime == null || endTime == null) return 0;

    final start = _timeToMinutes(startTime!);
    int end = _timeToMinutes(endTime!);

    // Если смена через полночь — делаем end больше start (на следующие сутки)
    if (end <= start) end += 24 * 60;

    int totalMinutes = end - start;

    // Вычитаем перерыв, но только ту часть, которая попадает в смену
    if (breakStart != null && breakEnd != null) {
      int bStart = _timeToMinutes(breakStart!);
      int bEnd = _timeToMinutes(breakEnd!);
      if (bEnd < bStart) bEnd += 24 * 60; // перерыв через полночь

      // Если смена уходит на следующие сутки, а перерыв выглядит «раньше» —
      // значит, он относится к следующему дню
      if (end > 24 * 60 && bEnd <= start) {
        bStart += 24 * 60;
        bEnd += 24 * 60;
      }

      final cStart = math.max(bStart, start);
      final cEnd = math.min(bEnd, end);

      if (cEnd > cStart) {
        totalMinutes -= cEnd - cStart;
      }
    }

    return totalMinutes.clamp(0, 24 * 60);
  }

  /// Конвертирует TimeOfDay в минуты с начала суток
  int _timeToMinutes(TimeOfDay time) {
    return time.hour * 60 + time.minute;
  }

  int getNightWorkMinutes() {
    if (type == 0 || startTime == null || endTime == null) return 0;

    final start = _timeToMinutes(startTime!);
    int end = _timeToMinutes(endTime!);
    if (end <= start) end += 24 * 60; // смена через полночь

    int nightMinutes = _nightOverlapAbs(start, end);

    // Вычитаем ночную часть перерыва
    if (breakStart != null && breakEnd != null) {
      int bStart = _timeToMinutes(breakStart!);
      int bEnd = _timeToMinutes(breakEnd!);
      if (bEnd < bStart) bEnd += 24 * 60; // перерыв через полночь

      // Если смена пересекает полночь, а перерыв «выглядит» более ранним —
      // значит, он относится к следующему дню
      if (end > 24 * 60 && bEnd <= start) {
        bStart += 24 * 60;
        bEnd += 24 * 60;
      }

      // Обрезаем перерыв по фактическому интервалу смены
      final cStart = math.max(bStart, start);
      final cEnd = math.min(bEnd, end);
      if (cEnd > cStart) {
        nightMinutes -= _nightOverlapAbs(cStart, cEnd);
      }
    }

    return nightMinutes.clamp(0, 8 * 60);
  }

  /// Норма = gross (от начала до конца смены, ВКЛЮЧАЯ перерыв)
  int get normMinutes {
    if (startTime == null || endTime == null) return 0;

    final start = _timeToMinutes(startTime!);
    final end = _timeToMinutes(endTime!);

    int totalMinutes;
    if (end > start) {
      totalMinutes = end - start;
    } else {
      // через полночь или суточная (равные времена = полные сутки)
      totalMinutes = (24 * 60 - start) + end;
    }

    return totalMinutes.clamp(0, 24 * 60);
  }

  Duration get normDuration => Duration(minutes: normMinutes);

  /// Ночное пересечение (22:00–06:00) на абсолютном интервале [from, to] в минутах.
  /// Корректно работает при переходе через полночь и для интервалов длиннее суток.
  int _nightOverlapAbs(int from, int to) {
    if (to <= from) return 0;

    int total = 0;
    // Начинаем с предыдущих суток, чтобы захватить ночное окно, начавшееся до from
    int dayStart = ((from ~/ (24 * 60)) - 1) * 24 * 60;

    while (dayStart <= to) {
      final nightStart = dayStart + 22 * 60; // 22:00
      final nightEnd = dayStart + 24 * 60 + 6 * 60; // 06:00 следующих суток

      final oStart = math.max(from, nightStart);
      final oEnd = math.min(to, nightEnd);
      if (oEnd > oStart) total += oEnd - oStart;

      dayStart += 24 * 60;
    }
    return total;
  }

  static TimeOfDay? _timeOfDayFromString(String? timeString) {
    if (timeString == null || timeString.isEmpty) return null;
    try {
      final parts = timeString.split(':');
      if (parts.length != 2) return null;
      final hour = int.parse(parts[0]);
      final minute = int.parse(parts[1]);
      return TimeOfDay(hour: hour, minute: minute);
    } catch (e) {
      return null;
    }
  }
}
