// lib/utils/shift_calculator.dart
import 'package:flutter/material.dart';
import 'dart:math' as math;

class ShiftCalculator {
  static DateTime toDT(TimeOfDay t, DateTime base) =>
      DateTime(base.year, base.month, base.day, t.hour, t.minute);

  static bool isShiftStarted(TimeOfDay? start, DateTime date) {
    if (date.isAfter(DateTime.now())) return false;
    final s = start ?? const TimeOfDay(hour: 0, minute: 0);
    if (s.hour == 0 && s.minute == 0) return false;
    final startDT = toDT(s, date);
    final now = DateTime.now();
    return now.isAtSameMomentAs(startDT) || now.isAfter(startDT);
  }

  static DateTime? getCutToNow(
    TimeOfDay start,
    TimeOfDay end,
    DateTime target,
  ) {
    final now = DateTime.now();
    if (target.isAfter(now)) return null;
    final startDT = toDT(start, target);
    if (now.isBefore(startDT)) return null;
    return now;
  }

  static int _nightOverlapSec(int pStart, int pEnd, int nStart, int nEnd) {
    int overlap = 0;
    final evStart = math.max(pStart, nStart);
    final evEnd = math.min(pEnd, 86400);
    if (evEnd > evStart) overlap += evEnd - evStart;
    final mStart = math.max(pStart, 0);
    final mEnd = math.min(pEnd, nEnd);
    if (mEnd > mStart) overlap += mEnd - mStart;
    return overlap;
  }

  /// Считает длительности строго по переданным временам.
  static Map<String, Duration> calcDurations({
    required TimeOfDay shiftStart,
    required TimeOfDay shiftEnd,
    TimeOfDay? breakStart,
    TimeOfDay? breakEnd,
    required DateTime date,
    Duration normDuration = Duration.zero,
    DateTime? cutToNow,
  }) {
    // Если времена нулевые — возвращаем нули (это просто защита от пустого ввода)
    if (shiftStart.hour == 0 &&
        shiftStart.minute == 0 &&
        shiftEnd.hour == 0 &&
        shiftEnd.minute == 0) {
      return {
        'total': Duration.zero,
        'night': Duration.zero,
        'overtime': Duration.zero,
      };
    }

    final start = toDT(shiftStart, date);
    DateTime end = toDT(shiftEnd, date);

    // Смена через полночь или суточная (равные времена = полные сутки)
    final int startMin = shiftStart.hour * 60 + shiftStart.minute;
    final int endMin = shiftEnd.hour * 60 + shiftEnd.minute;
    if (endMin <= startMin) {
      end = end.add(const Duration(days: 1));
    }

    // Обрезка до текущего времени
    if (cutToNow != null) {
      if (cutToNow.isBefore(start)) {
        end = start;
      } else if (cutToNow.isBefore(end)) {
        end = cutToNow;
      }
    }

    Duration gross = end.difference(start);
    if (gross.isNegative) gross = Duration.zero;

    Duration total = gross;
    int breakNightSec = 0;
    if (breakStart != null && breakEnd != null) {
      final int bStartMin = breakStart.hour * 60 + breakStart.minute;
      final int bEndMin = breakEnd.hour * 60 + breakEnd.minute;

      DateTime bStart = toDT(breakStart, date);
      DateTime bEnd = toDT(breakEnd, date);
      if (bEndMin <= bStartMin) {
        bEnd = bEnd.add(const Duration(days: 1));
      }

      DateTime? oStart;
      DateTime? oEnd;

      // Попытка 1: перерыв в день начала смены
      var s1 = start.isAfter(bStart) ? start : bStart;
      var e1 = end.isBefore(bEnd) ? end : bEnd;
      if (e1.isAfter(s1)) {
        oStart = s1;
        oEnd = e1;
      } else if (endMin <= startMin) {
        // Попытка 2: смена через полночь — перерыв на следующие сутки
        final bStart2 = bStart.add(const Duration(days: 1));
        final bEnd2 = bEnd.add(const Duration(days: 1));
        final s2 = start.isAfter(bStart2) ? start : bStart2;
        final e2 = end.isBefore(bEnd2) ? end : bEnd2;
        if (e2.isAfter(s2)) {
          oStart = s2;
          oEnd = e2;
        }
      }

      if (oStart != null && oEnd != null) {
        total -= oEnd.difference(oStart);

        int toSec(DateTime dt) => dt.hour * 3600 + dt.minute * 60 + dt.second;
        const int bnStart = 22 * 3600;
        const int bnEnd = 6 * 3600;
        final bsSec = toSec(oStart);
        final beSec = toSec(oEnd);
        if (beSec < bsSec) {
          breakNightSec += _nightOverlapSec(bsSec, 86400, bnStart, bnEnd);
          breakNightSec += _nightOverlapSec(0, beSec, bnStart, bnEnd);
        } else {
          breakNightSec += _nightOverlapSec(bsSec, beSec, bnStart, bnEnd);
        }
      }
    }

    if (total.isNegative) total = Duration.zero;

    int nightSec = 0;
    int toSec(DateTime dt) => dt.hour * 3600 + dt.minute * 60 + dt.second;
    final sSec = toSec(start);
    final eSec = toSec(end);
    const int nStart = 22 * 3600;
    const int nEnd = 6 * 3600;

    if (eSec <= sSec) {
      // смена переходит полночь (или полные сутки): ночи две половины
      nightSec += _nightOverlapSec(sSec, 86400, nStart, nEnd);
      nightSec += _nightOverlapSec(0, eSec, nStart, nEnd);
    } else {
      nightSec = _nightOverlapSec(sSec, eSec, nStart, nEnd);
    }

    nightSec = math.max(0, nightSec - breakNightSec);
    if (gross.inSeconds == 0) nightSec = 0;

    final overtime = (gross - normDuration).isNegative
        ? Duration.zero
        : gross - normDuration;

    return {
      'total': total,
      'night': Duration(seconds: nightSec),
      'overtime': overtime,
    };
  }

  static Map<String, double> calcAmounts({
    required Map<String, Duration> durations,
    required double hourlyRate,
    required double nightMultiplier,
    required double overtimeMultiplier,
  }) {
    final totalHrs = durations['total']!.inSeconds / 3600.0;
    final nightHrs = durations['night']!.inSeconds / 3600.0;
    final overtimeHrs = durations['overtime']!.inSeconds / 3600.0;

    final basePay = totalHrs * hourlyRate;
    final nightSum = nightHrs * hourlyRate * (nightMultiplier - 1.0);
    final overtimeSum = overtimeHrs * hourlyRate * (overtimeMultiplier - 1.0);

    return {
      'total': basePay + nightSum + overtimeSum,
      'night': nightSum,
      'overtime': overtimeSum,
    };
  }

  static String fmtDur(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
  }
}
