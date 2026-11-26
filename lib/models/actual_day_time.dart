import 'package:flutter/material.dart';

class ActualDayTime {
  final TimeOfDay? shiftStart;
  final TimeOfDay? shiftEnd;
  final TimeOfDay? breakStart;
  final TimeOfDay? breakEnd;
  final bool isModifiedWeekend;
  final bool hasTimeAdjustment;

  const ActualDayTime({
    this.shiftStart,
    this.shiftEnd,
    this.breakStart,
    this.breakEnd,
    this.isModifiedWeekend = false,
    this.hasTimeAdjustment = false,
  });

  factory ActualDayTime.fromJson(Map<String, dynamic> json) {
    return ActualDayTime(
      shiftStart: _timeOfDayFromJson(json['shiftStart']),
      shiftEnd: _timeOfDayFromJson(json['shiftEnd']),
      breakStart: _timeOfDayFromJson(json['breakStart']),
      breakEnd: _timeOfDayFromJson(json['breakEnd']),
      isModifiedWeekend: json['isModifiedWeekend'] ?? false,
      hasTimeAdjustment: json['hasTimeAdjustment'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'shiftStart': _timeOfDayToJson(shiftStart),
      'shiftEnd': _timeOfDayToJson(shiftEnd),
      'breakStart': _timeOfDayToJson(breakStart),
      'breakEnd': _timeOfDayToJson(breakEnd),
      'isModifiedWeekend': isModifiedWeekend,
      'hasTimeAdjustment': hasTimeAdjustment,
    };
  }

  static Map<String, int>? _timeOfDayToJson(TimeOfDay? timeOfDay) {
    if (timeOfDay == null) return null;
    return {'hour': timeOfDay.hour, 'minute': timeOfDay.minute};
  }

  // ✅ ИСПРАВЛЕНО: теперь возвращает null, если нет явных hour/minute
  static TimeOfDay? _timeOfDayFromJson(dynamic json) {
    if (json == null) return null;

    // Проверяем наличие ключей, а не просто берем значение по умолчанию
    final hour = json['hour'];
    final minute = json['minute'];

    // Если хотя бы одного ключа нет или они не числа — считаем, что времени нет
    if (hour == null || minute == null) {
      return null;
    }

    return TimeOfDay(hour: hour, minute: minute);
  }

  ActualDayTime copyWith({
    TimeOfDay? shiftStart,
    TimeOfDay? shiftEnd,
    TimeOfDay? breakStart,
    TimeOfDay? breakEnd,
    bool? isModifiedWeekend,
    bool? hasTimeAdjustment,
  }) {
    return ActualDayTime(
      shiftStart: shiftStart ?? this.shiftStart,
      shiftEnd:
          shiftEnd ??
          this.shiftEnd, // ⚠️ Тут была опечатка в твоем коде: "end" вместо "shiftEnd"
      breakStart: breakStart ?? this.breakStart,
      breakEnd: breakEnd ?? this.breakEnd,
      isModifiedWeekend: isModifiedWeekend ?? this.isModifiedWeekend,
      hasTimeAdjustment: hasTimeAdjustment ?? this.hasTimeAdjustment,
    );
  }
}
