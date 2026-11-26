import 'package:flutter/material.dart';

class ShiftSettings {
  final int type;
  final Color color;
  final TimeOfDay? startTime;
  final TimeOfDay? endTime;
  final TimeOfDay? breakStart;
  final TimeOfDay? breakEnd;
  final int? startNotificationMinutes;
  final int? endNotificationMinutes;
  final int? breakStartNotificationMinutes;
  final int? breakEndNotificationMinutes;
  final double hourlyRateRUB;
  final double nightMultiplier;

  ShiftSettings({
    required this.type,
    required this.color,
    this.startTime,
    this.endTime,
    this.breakStart,
    this.breakEnd,
    this.startNotificationMinutes,
    this.endNotificationMinutes,
    this.breakStartNotificationMinutes,
    this.breakEndNotificationMinutes,
    required this.hourlyRateRUB,
    required this.nightMultiplier,
  });

  Map<String, dynamic> toJson() => {
    'type': type,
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
    'startTime': _timeOfDayToJson(startTime),
    'endTime': _timeOfDayToJson(endTime),
    'breakStart': _timeOfDayToJson(breakStart),
    'breakEnd': _timeOfDayToJson(breakEnd),
    'startNotificationMinutes': startNotificationMinutes,
    'endNotificationMinutes': endNotificationMinutes,
    'breakStartNotificationMinutes': breakStartNotificationMinutes,
    'breakEndNotificationMinutes': breakEndNotificationMinutes,
    'hourlyRateRUB': hourlyRateRUB,
    'nightMultiplier': nightMultiplier,
  };

  factory ShiftSettings.fromJson(Map<String, dynamic> json) => ShiftSettings(
    type: json['type'],
    color: Color(json['color']),
    startTime: _timeOfDayFromJson(json['startTime']),
    endTime: _timeOfDayFromJson(json['endTime']),
    breakStart: _timeOfDayFromJson(json['breakStart']),
    breakEnd: _timeOfDayFromJson(json['breakEnd']),
    startNotificationMinutes: json['startNotificationMinutes'],
    endNotificationMinutes: json['endNotificationMinutes'],
    breakStartNotificationMinutes: json['breakStartNotificationMinutes'],
    breakEndNotificationMinutes: json['breakEndNotificationMinutes'],
    hourlyRateRUB: json['hourlyRateRUB'],
    nightMultiplier: json['nightMultiplier'],
  );

  static Map<String, int>? _timeOfDayToJson(TimeOfDay? timeOfDay) {
    if (timeOfDay == null) return null;
    return {'hour': timeOfDay.hour, 'minute': timeOfDay.minute};
  }

  static TimeOfDay? _timeOfDayFromJson(dynamic json) {
    if (json == null) return null;
    try {
      final hour = json['hour'] ?? 0;
      final minute = json['minute'] ?? 0;
      if (hour >= 0 && hour <= 23 && minute >= 0 && minute <= 59) {
        return TimeOfDay(hour: hour, minute: minute);
      }
      return null;
    } catch (e) {
      return null;
    }
  }
}

class ScheduleStructure {
  final DateTime? startDate;
  final List<ShiftSettings> shifts;
  final int cycleLength;

  ScheduleStructure({
    required this.startDate,
    required this.shifts,
    required this.cycleLength,
  });

  Map<String, dynamic> toJson() => {
    'startDate': startDate?.toIso8601String(),
    'shifts': shifts.map((s) => s.toJson()).toList(),
    'cycleLength': cycleLength,
  };

  factory ScheduleStructure.fromJson(Map<String, dynamic> json) =>
      ScheduleStructure(
        startDate: json['startDate'] != null
            ? DateTime.parse(json['startDate'])
            : null,
        shifts: (json['shifts'] as List)
            .map((s) => ShiftSettings.fromJson(s))
            .toList(),
        cycleLength: json['cycleLength'],
      );
}
