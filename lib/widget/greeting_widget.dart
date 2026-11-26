import 'package:flutter/material.dart';
import 'dart:async';
import 'package:intl/intl.dart';

import '/schedule.dart';
import '/schedule_storage.dart';
import '/shift.dart';
import '/models/actual_day_time.dart';
import '/utils/shift_calculator.dart';
import '/models/work_item.dart';
import 'package:mmm_app/l10n/app_localizations.dart';
import 'package:mmm_app/storage/json_file_storage.dart';

class GreetingWidget extends StatefulWidget {
  final Color textColor;
  final List<WorkItem> works;
  final double? maxWidth;
  final Locale? currentLocale;
  final AppLocalizations? l10n;

  // ✅ ДОБАВЛЕНО: валюта отображения и конвертация
  final String selectedCurrencyCode;
  final double Function(double, double, String, DateTime)? convertFromItem;

  const GreetingWidget({
    super.key,
    required this.textColor,
    required this.works,
    this.maxWidth,
    this.currentLocale,
    this.l10n,
    required this.selectedCurrencyCode, // ✅
    this.convertFromItem, // ✅
  });

  @override
  State<GreetingWidget> createState() => _GreetingWidgetState();
}

class _GreetingWidgetState extends State<GreetingWidget> {
  Timer? _timer;
  Schedule? _schedule;
  List<WorkItem> _works = const [];
  final JsonFileStorage _worksStorage = JsonFileStorage();
  bool _isLoading = true;

  // ИСПРАВЛЕНО: Берем код языка из переданного currentLocale, fallback на 'ru'
  String _getLocaleCode() {
    if (widget.currentLocale != null) {
      return widget.currentLocale!.languageCode;
    }
    return 'ru';
  }

  NumberFormat _getCurrencyFormat() {
    return NumberFormat.currency(
      locale: _getLocaleCode(),
      symbol: Schedule.getCurrencySymbol(widget.selectedCurrencyCode),
      decimalDigits: 2,
    );
  }

  @override
  void initState() {
    super.initState();
    _loadSchedule();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_isCurrentlyWorking() || _getTimeUntilShiftStart() != null) {
        setState(() {});
      }
    });
    scheduleVersionNotifier.addListener(_reloadSchedule);
  }

  @override
  void dispose() {
    _timer?.cancel();
    scheduleVersionNotifier.removeListener(_reloadSchedule);
    super.dispose();
  }

  Future<void> _reloadSchedule() async {
    await _loadSchedule();
  }

  Future<void> _loadSchedule() async {
    final storage = ScheduleStorage();
    final schedule = await storage.loadSchedule();
    final works = await _worksStorage.loadData();
    if (mounted) {
      setState(() {
        _schedule = schedule;
        _works = works;
        _isLoading = false;
      });
    }
  }

  double _calcMonthEarningsUpToNow() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    double total = 0.0;

    final countedDates = <DateTime>{};

    final activeSource = _getActiveShiftSource();
    final activeDate = activeSource != null
        ? DateTime(
            activeSource.date.year,
            activeSource.date.month,
            activeSource.date.day,
          )
        : null;

    for (final work in _works) {
      // ← БЫЛО: widget.works
      if (work.date.year != now.year || work.date.month != now.month) {
        continue;
      }

      final workDate = DateTime(work.date.year, work.date.month, work.date.day);

      if (workDate.isAfter(today)) {
        continue;
      }

      if (activeDate != null && workDate == activeDate) {
        continue;
      }

      if (!countedDates.contains(workDate)) {
        total +=
            widget.convertFromItem?.call(
              work.tariffTotal,
              work.exchangeRateToRub,
              widget.selectedCurrencyCode,
              workDate,
            ) ??
            work.tariffTotal;
        total +=
            widget.convertFromItem?.call(
              work.tariffNight,
              work.exchangeRateToRub,
              widget.selectedCurrencyCode,
              workDate,
            ) ??
            work.tariffNight;
        total +=
            widget.convertFromItem?.call(
              work.tariffOvertime,
              work.exchangeRateToRub,
              widget.selectedCurrencyCode,
              workDate,
            ) ??
            work.tariffOvertime;
        countedDates.add(workDate);
      }
    }

    return total;
  }

  ActualDayTime? _getActualTimeForDate(DateTime date) {
    if (_schedule?.actualDayTimes == null) return null;
    final key = DateTime(date.year, date.month, date.day);
    return _schedule!.actualDayTimes![key];
  }

  Shift? _getShiftForDate(DateTime date) {
    if (_schedule == null || _schedule!.startDate == null) return null;
    if (_schedule!.shifts.isEmpty) return null;

    final checkDate = DateTime(date.year, date.month, date.day);
    final startDate = DateTime(
      _schedule!.startDate!.year,
      _schedule!.startDate!.month,
      _schedule!.startDate!.day,
    );

    int daysDiff = checkDate.difference(startDate).inDays;
    if (daysDiff < 0) return null;

    final totalDays = _schedule!.totalDays;
    if (totalDays > 0 && daysDiff >= totalDays) {
      daysDiff = daysDiff % totalDays;
    }

    int positionCounter = 0;
    for (final shift in _schedule!.shifts) {
      final shiftLength = shift.count;
      if (positionCounter <= daysDiff &&
          daysDiff < positionCounter + shiftLength) {
        return shift;
      }
      positionCounter += shiftLength;
    }
    return null;
  }

  _ActiveShiftSource? _getActiveShiftSource() {
    final now = DateTime.now();

    // 1. Сегодняшняя смена
    final todayShift = _getShiftForDate(now);
    final todayActual = _getActualTimeForDate(now);

    if (todayActual != null &&
        todayActual.hasTimeAdjustment &&
        todayActual.shiftStart != null &&
        todayActual.shiftEnd != null) {
      final start = todayActual.shiftStart!;
      final end = todayActual.shiftEnd!;

      final startDT = DateTime(
        now.year,
        now.month,
        now.day,
        start.hour,
        start.minute,
      );

      DateTime endDT = DateTime(
        now.year,
        now.month,
        now.day,
        end.hour,
        end.minute,
      );

      if (end.hour < start.hour ||
          (end.hour == start.hour && end.minute < start.minute)) {
        endDT = endDT.add(const Duration(days: 1));
      }

      if ((now.isAfter(startDT) || now.isAtSameMomentAs(startDT)) &&
          (now.isBefore(endDT) || now.isAtSameMomentAs(endDT))) {
        return _ActiveShiftSource(date: now, shift: todayShift);
      }
    }

    if (todayShift != null && todayShift.type != 0) {
      final start = todayActual?.shiftStart ?? todayShift.startTime;
      final end = todayActual?.shiftEnd ?? todayShift.endTime;

      if (start != null && end != null) {
        final startDT = DateTime(
          now.year,
          now.month,
          now.day,
          start.hour,
          start.minute,
        );

        DateTime endDT = DateTime(
          now.year,
          now.month,
          now.day,
          end.hour,
          end.minute,
        );

        if (end.hour < start.hour ||
            (end.hour == start.hour && end.minute < start.minute)) {
          endDT = endDT.add(const Duration(days: 1));
        }

        if ((now.isAfter(startDT) || now.isAtSameMomentAs(startDT)) &&
            (now.isBefore(endDT) || now.isAtSameMomentAs(endDT))) {
          return _ActiveShiftSource(date: now, shift: todayShift);
        }
      }
    }

    // 2. Вчерашняя смена
    final yesterday = now.subtract(const Duration(days: 1));
    final yesterdayShift = _getShiftForDate(yesterday);
    final yesterdayActual = _getActualTimeForDate(yesterday);

    if (yesterdayActual != null &&
        yesterdayActual.hasTimeAdjustment &&
        yesterdayActual.shiftStart != null &&
        yesterdayActual.shiftEnd != null) {
      final start = yesterdayActual.shiftStart!;
      final end = yesterdayActual.shiftEnd!;

      if (end.hour < start.hour ||
          (end.hour == start.hour && end.minute < start.minute)) {
        final startDT = DateTime(
          yesterday.year,
          yesterday.month,
          yesterday.day,
          start.hour,
          start.minute,
        );
        final endDT = DateTime(
          now.year,
          now.month,
          now.day,
          end.hour,
          end.minute,
        );

        if ((now.isAfter(startDT) || now.isAtSameMomentAs(startDT)) &&
            (now.isBefore(endDT) || now.isAtSameMomentAs(endDT))) {
          return _ActiveShiftSource(date: yesterday, shift: yesterdayShift);
        }
      }
    }

    if (yesterdayShift != null && yesterdayShift.type != 0) {
      final start = yesterdayActual?.shiftStart ?? yesterdayShift.startTime;
      final end = yesterdayActual?.shiftEnd ?? yesterdayShift.endTime;

      if (start != null && end != null) {
        if (end.hour < start.hour ||
            (end.hour == start.hour && end.minute < start.minute)) {
          final startDT = DateTime(
            yesterday.year,
            yesterday.month,
            yesterday.day,
            start.hour,
            start.minute,
          );
          final endDT = DateTime(
            now.year,
            now.month,
            now.day,
            end.hour,
            end.minute,
          );

          if ((now.isAfter(startDT) || now.isAtSameMomentAs(startDT)) &&
              (now.isBefore(endDT) || now.isAtSameMomentAs(endDT))) {
            return _ActiveShiftSource(date: yesterday, shift: yesterdayShift);
          }
        }
      }
    }

    return null;
  }

  TimeOfDay? _getEffectiveStartTime() {
    final source = _getActiveShiftSource();
    if (source == null) return null;
    final actual = _getActualTimeForDate(source.date);
    return actual?.shiftStart ?? source.shift?.startTime;
  }

  TimeOfDay? _getEffectiveEndTime() {
    final source = _getActiveShiftSource();
    if (source == null) return null;
    final actual = _getActualTimeForDate(source.date);
    return actual?.shiftEnd ?? source.shift?.endTime;
  }

  TimeOfDay? _getEffectiveBreakStart() {
    final source = _getActiveShiftSource();
    if (source == null) return null;
    final actual = _getActualTimeForDate(source.date);
    return actual?.breakStart ?? source.shift?.breakStart;
  }

  TimeOfDay? _getEffectiveBreakEnd() {
    final source = _getActiveShiftSource();
    if (source == null) return null;
    final actual = _getActualTimeForDate(source.date);
    return actual?.breakEnd ?? source.shift?.breakEnd;
  }

  Duration _getEffectiveNormDuration() {
    return _getActiveShiftSource()?.shift?.normDuration ?? Duration.zero;
  }

  bool _isCurrentlyWorking() {
    return _getActiveShiftSource() != null;
  }

  Map<String, double> _calcLiveAmounts() {
    final source = _getActiveShiftSource();
    if (source == null) {
      return {'totalAmount': 0.0, 'grandTotal': 0.0};
    }

    final activeDate = source.date;
    final startTOD = _getEffectiveStartTime();
    final endTOD = _getEffectiveEndTime();
    final breakStartTOD = _getEffectiveBreakStart();
    final breakEndTOD = _getEffectiveBreakEnd();

    if (startTOD == null || endTOD == null) {
      return {'totalAmount': 0.0, 'grandTotal': 0.0};
    }

    final now = DateTime.now();
    final startDT = DateTime(
      activeDate.year,
      activeDate.month,
      activeDate.day,
      startTOD.hour,
      startTOD.minute,
    );

    if (now.isBefore(startDT)) {
      return {'totalAmount': 0.0, 'grandTotal': 0.0};
    }

    final cutToNow = ShiftCalculator.getCutToNow(startTOD, endTOD, activeDate);

    final durations = ShiftCalculator.calcDurations(
      shiftStart: startTOD,
      shiftEnd: endTOD,
      breakStart: breakStartTOD,
      breakEnd: breakEndTOD,
      date: activeDate,
      normDuration: _getEffectiveNormDuration(),
      cutToNow: cutToNow,
    );

    final amounts = ShiftCalculator.calcAmounts(
      durations: durations,
      hourlyRate: _schedule?.globalHourlyRate ?? 0.0,
      nightMultiplier: _schedule?.globalNightMultiplier ?? 1.5,
      overtimeMultiplier: _schedule?.globalOvertimeMultiplier ?? 2.0,
    );

    final totalAmount = amounts['total']!;
    return {'totalAmount': totalAmount, 'grandTotal': totalAmount};
  }

  Duration? _getTimeUntilShiftStart() {
    final now = DateTime.now();
    if (_isCurrentlyWorking()) return null;

    final todayShift = _getShiftForDate(now);
    if (todayShift != null &&
        todayShift.type != 0 &&
        todayShift.startTime != null) {
      final actual = _getActualTimeForDate(now);
      final startTOD = actual?.shiftStart ?? todayShift.startTime!;

      final startDT = DateTime(
        now.year,
        now.month,
        now.day,
        startTOD.hour,
        startTOD.minute,
      );

      if (now.isBefore(startDT)) {
        return startDT.difference(now);
      }
    }

    for (int i = 1; i <= 7; i++) {
      final checkDate = now.add(Duration(days: i));
      final shift = _getShiftForDate(checkDate);
      if (shift != null && shift.type != 0 && shift.startTime != null) {
        final startDT = DateTime(
          checkDate.year,
          checkDate.month,
          checkDate.day,
          shift.startTime!.hour,
          shift.startTime!.minute,
        );
        return startDT.difference(now);
      }
    }

    return null;
  }

  @override
  Widget build(BuildContext context) {
    Widget content = SizedBox(
      width: widget.maxWidth ?? double.infinity,
      child: _buildContent(),
    );

    return content;
  }

  Widget _buildContent() {
    if (_isLoading || _schedule == null) {
      // Пока график не загружен — показываем приветствие как заглушку
      final text = widget.l10n?.greeting ?? 'Hello';
      return _buildSafeText(text);
    }

    final schedule = _schedule!;

    final isWorking = _isCurrentlyWorking();

    final width = MediaQuery.of(context).size.width;
    double baseFontSize = 18.0;
    double scale = width / 375;
    const double minFontSize = 10.0;
    const double maxFontSize = 18.0;
    double fontSize = (baseFontSize * scale).clamp(minFontSize, maxFontSize);

    if (isWorking) {
      final sums = _calcLiveAmounts();
      final liveAmount = sums['totalAmount']!;

      final monthTotal = _calcMonthEarningsUpToNow();

      final activeSource = _getActiveShiftSource()!; // здесь точно не null
      final activeDate = activeSource.date;

      double convert(double amountInScheduleCurrency) =>
          widget.convertFromItem != null
          ? widget.convertFromItem!(
              amountInScheduleCurrency,
              schedule.globalExchangeRateToRub,
              widget.selectedCurrencyCode,
              activeDate,
            )
          : amountInScheduleCurrency;

      final double convertedTotal = monthTotal + convert(liveAmount);
      final currencyFormat = _getCurrencyFormat();

      final label = widget.l10n?.totalLabel ?? 'Total';

      return _buildSafeText(
        '$label ${currencyFormat.format(convertedTotal)}',
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.bold,
          color: Colors.green,
        ),
      );
    }

    final timeUntil = _getTimeUntilShiftStart();
    if (timeUntil != null) {
      // ... весь блок с отсчётом без изменений ...
      final h = timeUntil.inHours;
      final m = timeUntil.inMinutes.remainder(60);
      final s = timeUntil.inSeconds.remainder(60);

      final hoursStr = h.toString().padLeft(2, '0');
      final minsStr = m.toString().padLeft(2, '0');
      final secsStr = s.toString().padLeft(2, '0');

      final baseStyle = TextStyle(
        fontSize: fontSize,
        fontWeight: FontWeight.bold,
        color: widget.textColor,
      );

      final redStyle = TextStyle(
        fontSize: fontSize,
        fontWeight: FontWeight.bold,
        color: Colors.red,
      );

      final prefixText = widget.l10n?.youHave ?? 'You have ';

      List<TextSpan> spans = [
        TextSpan(text: prefixText),
        _digitSpan(hoursStr[0], redStyle, baseStyle),
        _digitSpan(hoursStr[1], redStyle, baseStyle),
        TextSpan(text: ':'),
        _digitSpan(minsStr[0], redStyle, baseStyle),
        _digitSpan(minsStr[1], redStyle, baseStyle),
        TextSpan(text: ':'),
        _digitSpan(secsStr[0], redStyle, baseStyle),
        _digitSpan(secsStr[1], redStyle, baseStyle),
      ];

      return Center(
        child: Text.rich(
          TextSpan(style: baseStyle, children: spans),
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      );
    }

    // ═══ ИЗМЕНЁННАЯ ФИНАЛЬНАЯ ВЕТКА ═══
    // Привет показываем ТОЛЬКО если графика нет вообще.
    // Если график есть, но ни активной смены, ни отсчёта — молчим.
    final hasSchedule =
        schedule.startDate != null && schedule.shifts.isNotEmpty;

    if (!hasSchedule) {
      return _buildSafeText(
        widget.l10n?.greeting ?? 'Hello',
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.bold,
          color: widget.textColor,
        ),
      );
    }

    return const SizedBox.shrink();
  }

  // Вспомогательный метод для создания TextSpan с условным цветом
  TextSpan _digitSpan(String digit, TextStyle redStyle, TextStyle baseStyle) {
    if (digit == '1') {
      return TextSpan(text: digit, style: redStyle);
    }
    return TextSpan(text: digit, style: baseStyle);
  }

  /// Обертка для текста, гарантирующая адаптацию под ширину
  Widget _buildSafeText(String text, {TextStyle? style}) {
    return Center(
      child: Text(
        text,
        style: style,
        textAlign: TextAlign.center,
        overflow: TextOverflow.ellipsis,
        maxLines: 1,
      ),
    );
  }
}

class _ActiveShiftSource {
  final DateTime date;
  final Shift? shift;

  _ActiveShiftSource({required this.date, required this.shift});
}
