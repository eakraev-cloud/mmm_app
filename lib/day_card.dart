import 'package:flutter/material.dart';
import 'package:intl/intl.dart'; // Для форматирования даты
import 'package:mmm_app/l10n/app_localizations.dart';
import 'package:mmm_app/models/actual_day_time.dart';
import '../services/currency_service.dart';
import 'package:mmm_app/models/work_item.dart';
import 'package:mmm_app/widget/work_table_widget.dart';
import 'package:mmm_app/utils/shift_calculator.dart';
import 'package:mmm_app/schedule.dart';
import 'shift.dart';
import 'dart:async';

String formatTariffLine(
  Map<String, double> amounts,
  String currencySymbol,
  AppLocalizations l10n, {
  required String locale,
}) {
  final total = amounts['total'] ?? 0.0;
  final night = amounts['night'] ?? 0.0;
  final overtime = amounts['overtime'] ?? 0.0;

  // symbol: '' — иначе NumberFormat добавит свой «₽» и знак задублируется
  final fmt = NumberFormat.currency(
    locale: locale,
    symbol: '',
    decimalDigits: 2,
  );

  final formattedTotal = fmt.format(total);
  final formattedNight = fmt.format(night);
  final formattedOvertime = fmt.format(overtime);

  return '${l10n.tariffLabel}: $formattedTotal $currencySymbol ($formattedNight) ($formattedOvertime)';
}

class DayCard extends StatefulWidget {
  final DateTime date;
  final bool isWeekend;
  final bool isHoliday;
  final String? holidayName;
  final Shift? shift;

  // Плановое время (из графика)
  final TimeOfDay? shiftStartTime;
  final TimeOfDay? shiftEndTime;
  final TimeOfDay? breakStartTime;
  final TimeOfDay? breakEndTime;

  // Фактическое время (сохранённые отклонения)
  final TimeOfDay? actualShiftStartTime;
  final TimeOfDay? actualShiftEndTime;
  final TimeOfDay? actualBreakStartTime;
  final TimeOfDay? actualBreakEndTime;

  /// ЕДИНСТВЕННЫЙ колбэк: родитель сам решает — сохранять отклонение или считать это сбросом.
  final Function(
    TimeOfDay? shiftStart,
    TimeOfDay? shiftEnd,
    TimeOfDay? breakStart,
    TimeOfDay? breakEnd,
  )?
  onTimeValuesChanged;

  final bool isModifiedWeekend;
  final List<WorkItem>? works;
  final void Function(List<WorkItem>)? onWorkItemsChanged;
  final Schedule schedule;

  // ✅ ДОБАВЛЕНО: валюта отображения и конвертация
  final String selectedCurrencyCode;
  final double Function(double, double, String, DateTime)? convertFromItem;

  const DayCard({
    super.key,
    required this.date,
    required this.isWeekend,
    required this.isHoliday,
    required this.schedule,
    this.holidayName,
    this.shift,
    this.shiftStartTime,
    this.shiftEndTime,
    this.breakStartTime,
    this.breakEndTime,
    this.actualShiftStartTime,
    this.actualShiftEndTime,
    this.actualBreakStartTime,
    this.actualBreakEndTime,
    this.onTimeValuesChanged,
    this.isModifiedWeekend = false,
    this.works,
    this.onWorkItemsChanged,

    // ✅ ДОБАВЛЕНО
    required this.selectedCurrencyCode,
    this.convertFromItem,
  });

  @override
  State<DayCard> createState() => _DayCardState();
}

class _DayCardState extends State<DayCard> {
  TimeOfDay? _localActualShiftStartTime;
  TimeOfDay? _localActualShiftEndTime;
  TimeOfDay? _localActualBreakStartTime;
  TimeOfDay? _localActualBreakEndTime;

  Map<String, double> _currencyRates = {'RUB': 1.0, 'USD': 0.0, 'EUR': 0.0};
  DateTime? _ratesDate;

  static const double _uniformSpacing =
      3.0; // Единое расстояние между строками — как между курсами валют

  /// Конвертирует TimeOfDay в DateTime для расчётов
  DateTime _timeOfDayToDateTime(TimeOfDay time, DateTime baseDate) {
    return DateTime(
      baseDate.year,
      baseDate.month,
      baseDate.day,
      time.hour,
      time.minute,
    );
  }

  bool _isShiftStarted() {
    // Будущие даты — не считаем
    if (_isFutureDate(widget.date)) return false;

    final TimeOfDay startTOD =
        _localActualShiftStartTime ??
        widget.shiftStartTime ??
        const TimeOfDay(hour: 0, minute: 0);

    // Если начало 00:00 и нет явного признака смены — считаем, что ещё не началось
    // (это важно, чтобы не считать «ночные» часы по умолчанию, если смена не задана)
    if (startTOD.hour == 0 && startTOD.minute == 0) {
      return false;
    }

    final DateTime startDT = _timeOfDayToDateTime(startTOD, widget.date);
    final DateTime now = DateTime.now();

    return now.isAtSameMomentAs(startDT) || now.isAfter(startDT);
  }

  /// Проверяет, является ли дата будущей (относительно текущего времени)
  bool _isFutureDate(DateTime date) {
    final now = DateTime.now();
    return date.isAfter(now);
  }

  /// Определяет, можно ли редактировать время для данной даты
  bool _canEditTime() {
    // Разрешаем редактировать время, если дата не будущая.
    // Никаких проверок «не больше текущего времени».
    return !_isFutureDate(widget.date);
  }

  @override
  void initState() {
    super.initState();
    _updateLocalTimes();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadCurrencyRates();
    });
  }

  void _updateLocalTimes() {
    _localActualShiftStartTime = widget.actualShiftStartTime;
    _localActualShiftEndTime = widget.actualShiftEndTime;
    _localActualBreakStartTime = widget.actualBreakStartTime;
    _localActualBreakEndTime = widget.actualBreakEndTime;
  }

  Future<void> _loadCurrencyRates() async {
    try {
      final currencyService = CurrencyService();
      final info = await currencyService.fetchRatesWithDate(widget.date);
      if (!mounted) return;
      setState(() {
        _currencyRates = info.rates;
        _ratesDate = info.rateDate; // реальная дата курса из ответа ЦБ / кэша
      });
    } catch (e) {
      final detail = CachedRates.forDateDetailed(widget.date);
      if (!mounted) return;
      setState(() {
        _currencyRates = detail?.$2 ?? {'RUB': 1.0, 'USD': 0.0, 'EUR': 0.0};
        _ratesDate = detail?.$1 ?? widget.date;
      });
    }
  }

  /// Синхронизирует все WorkItem с текущими часами/суммами смены
  void _syncAllWorksWithCurrentShift() {
    if (!_isShiftStarted()) {
      if (widget.works != null) {
        final List<WorkItem> resetItems = widget.works!.map((work) {
          return work.copyWith(
            hours: 0.0,
            nightHours: 0.0,
            overtimeHours: 0.0,
            tariffTotal: 0.0,
            tariffNight: 0.0,
            tariffOvertime: 0.0,
          );
        }).toList();
        widget.onWorkItemsChanged?.call(resetItems);
      }
      return;
    }

    if (widget.works == null) return;

    final shiftStart =
        _localActualShiftStartTime ??
        widget.shiftStartTime ??
        const TimeOfDay(hour: 0, minute: 0);
    final shiftEnd =
        _localActualShiftEndTime ??
        widget.shiftEndTime ??
        const TimeOfDay(hour: 0, minute: 0);

    final cutToNow = _getCutToNow(shiftStart, shiftEnd, widget.date);

    final durations = ShiftCalculator.calcDurations(
      shiftStart: shiftStart,
      shiftEnd: shiftEnd,
      breakStart: _localActualBreakStartTime ?? widget.breakStartTime,
      breakEnd: _localActualBreakEndTime ?? widget.breakEndTime,
      date: widget.date,
      normDuration: widget.shift?.normDuration ?? Duration.zero,
      cutToNow: cutToNow,
    );

    final amounts = ShiftCalculator.calcAmounts(
      durations: durations,
      hourlyRate: widget.schedule.globalHourlyRate ?? 0.0,
      nightMultiplier: widget.schedule.globalNightMultiplier ?? 1.5,
      overtimeMultiplier: widget.schedule.globalOvertimeMultiplier ?? 2.0,
    );

    final List<WorkItem> updatedItems = widget.works!.map((work) {
      return work.copyWith(
        hours: durations['total']!.inSeconds / 3600.0,
        nightHours: durations['night']!.inSeconds / 3600.0,
        overtimeHours: durations['overtime']!.inSeconds / 3600.0,
        tariffTotal: amounts['total']!,
        tariffNight: amounts['night']!,
        tariffOvertime: amounts['overtime']!,
        exchangeRateToRub: widget.schedule.globalExchangeRateToRub, // НОВОЕ
      );
    }).toList();

    widget.onWorkItemsChanged?.call(updatedItems);
  }

  void _onTimeChanged(ActualDayTime newTimes) {
    setState(() {
      _localActualShiftStartTime = newTimes.shiftStart;
      _localActualShiftEndTime = newTimes.shiftEnd;
      _localActualBreakStartTime = newTimes.breakStart;
      _localActualBreakEndTime = newTimes.breakEnd;
    });

    _syncAllWorksWithCurrentShift();

    final bool isModified =
        !_timesEqual(newTimes.shiftStart, widget.shiftStartTime) ||
        !_timesEqual(newTimes.shiftEnd, widget.shiftEndTime) ||
        !_timesEqual(newTimes.breakStart, widget.breakStartTime) ||
        !_timesEqual(newTimes.breakEnd, widget.breakEndTime);

    if (!isModified) {
      widget.onTimeValuesChanged?.call(null, null, null, null);
    } else {
      widget.onTimeValuesChanged?.call(
        newTimes.shiftStart,
        newTimes.shiftEnd,
        newTimes.breakStart,
        newTimes.breakEnd,
      );
    }
  }

  bool _timesEqual(TimeOfDay? a, TimeOfDay? b) {
    if (a == null && b == null) return true;

    final TimeOfDay zeroTime = const TimeOfDay(hour: 0, minute: 0);

    if (a == null) {
      return b == zeroTime;
    }
    if (b == null) {
      return a == zeroTime;
    }

    return a.hour == b.hour && a.minute == b.minute;
  }

  @override
  void didUpdateWidget(DayCard oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.actualShiftStartTime != widget.actualShiftStartTime ||
        oldWidget.actualShiftEndTime != widget.actualShiftEndTime ||
        oldWidget.actualBreakStartTime != widget.actualBreakStartTime ||
        oldWidget.actualBreakEndTime != widget.actualBreakEndTime) {
      _updateLocalTimes();
      _syncAllWorksWithCurrentShift();
    }

    // Дата изменилась (State переиспользован) — перезагрузить курсы
    if (oldWidget.date.year != widget.date.year ||
        oldWidget.date.month != widget.date.month ||
        oldWidget.date.day != widget.date.day) {
      _updateLocalTimes();
      _loadCurrencyRates();
    }
  }

  Color _getDefaultTextColor(BuildContext context) {
    return Theme.of(context).colorScheme.onSurface;
  }

  Color _getDayCardBgColor(BuildContext context) {
    return Theme.of(context).colorScheme.surfaceContainerLowest;
  }

  @override
  Widget build(BuildContext context) {
    final formattedDate = _formatDate(context, widget.date);
    final textStyle = _getDateTextStyle(context);
    final backgroundColor = _getDayCardBgColor(context);
    final double verticalSpace = _calculateVerticalSpacing(context);

    // Минимальная высота карточки.
    final minHeight = 110.0;

    return SafeArea(
      child: Padding(
        padding:
            EdgeInsets.symmetric(horizontal: 4, vertical: 4) +
            EdgeInsets.only(bottom: _getBottomPadding(context)),
        child: Container(
          padding: EdgeInsets.zero,
          constraints: BoxConstraints(
            minHeight: minHeight,
            maxWidth: _getDialogWidth(context),
          ),

          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),

          child: Padding(
            padding: EdgeInsets.only(
              left: _calculateLeftPadding(context) * 0.5,
              right: 8,
              top: 8.0,
              bottom: 8.0,
            ),

            child: SingleChildScrollView(
              physics:
                  const ClampingScrollPhysics(), // или AlwaysScrollableScrollPhysics(), если нужен скролл всегда
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    formattedDate,
                    style: textStyle,
                    textAlign: TextAlign.center,
                    softWrap: true, // ✅ разрешает перенос строки
                    overflow: TextOverflow
                        .visible, // ✅ показывает весь текст (без многоточия)
                    maxLines:
                        null, // (опционально) явно разрешаем любое число строк
                  ),

                  SizedBox(height: (verticalSpace > 6 ? verticalSpace : 10)),

                  _buildShiftTimeInfo(context),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  DateTime? _getCutToNow(TimeOfDay start, TimeOfDay end, DateTime targetDate) {
    final now = DateTime.now();
    if (targetDate.isAfter(now)) return null;

    final DateTime startDT = _timeOfDayToDateTime(start, targetDate);

    // Если смена ещё не началась — не считаем
    if (now.isBefore(startDT)) return null;

    // Если началась — возвращаем текущее время.
    // Логика внутри _calculateShiftDuration сама обрежет его, если оно больше конца смены.
    return now;
  }

  /// Возвращает true, если смена сейчас активна (текущее время <= времени окончания смены).
  /// Учитывает переход смены через полночь.
  bool _isShiftActiveNow() {
    final now = DateTime.now();

    // Если дата карточки — будущая, смена не может быть активной
    if (widget.date.isAfter(now)) return false;

    final TimeOfDay startTOD =
        _localActualShiftStartTime ??
        widget.shiftStartTime ??
        const TimeOfDay(hour: 0, minute: 0);
    final TimeOfDay endTOD =
        _localActualShiftEndTime ??
        widget.shiftEndTime ??
        const TimeOfDay(hour: 0, minute: 0);

    // 1. Строим DateTime начала и конца на базе даты карточки
    final DateTime startDT = _timeOfDayToDateTime(startTOD, widget.date);
    DateTime endDT = _timeOfDayToDateTime(endTOD, widget.date);

    // 2. Если смена переходит через полночь (конец раньше начала), добавляем день
    if (endTOD.hour < startTOD.hour ||
        (endTOD.hour == startTOD.hour && endTOD.minute < startTOD.minute)) {
      endDT = endDT.add(const Duration(days: 1));
    }

    // 3. Сравниваем: активна ли смена прямо сейчас?
    final bool isAfterOrEqualStart =
        now.isAtSameMomentAs(startDT) || now.isAfter(startDT);
    final bool isBeforeOrEqualEnd =
        now.isBefore(endDT) || now.isAtSameMomentAs(endDT);

    return isAfterOrEqualStart && isBeforeOrEqualEnd;
  }

  /// Строит блок с информацией о времени смены и перерыва, включая расчёт длительности
  Widget _buildShiftTimeInfo(BuildContext context) {
    final List<Widget> timeItems = <Widget>[];
    final DateTime now = DateTime.now();
    final bool isFuture = widget.date.isAfter(now);

    bool canEdit = !isFuture;

    final List<WorkItem> filteredWorks = (widget.works ?? [])
        .where((work) => DateUtils.isSameDay(work.date, widget.date))
        .toList();

    if (isFuture) {
      timeItems.add(
        Text(
          AppLocalizations.of(context)!.futureDateEditUnavailable,
          style: TextStyle(
            fontSize: _calculateTextSize(context),
            color: Colors.red[500],
            fontStyle: FontStyle.italic,
          ),
        ),
      );
      timeItems.add(const SizedBox(height: _uniformSpacing));
    }

    // Отображаемые времена (для UI)
    final TimeOfDay displayShiftStart =
        _localActualShiftStartTime ??
        widget.shiftStartTime ??
        const TimeOfDay(hour: 0, minute: 0);
    final TimeOfDay displayShiftEnd =
        _localActualShiftEndTime ??
        widget.shiftEndTime ??
        const TimeOfDay(hour: 0, minute: 0);

    timeItems.addAll([
      _buildTimeItem(
        context,
        AppLocalizations.of(context)!.shiftStart,
        _formatTimeOfDay(displayShiftStart),
        Theme.of(context).colorScheme.onPrimaryContainer,
        isClickable: canEdit,
        onTap: canEdit
            ? () => _showTimePicker(context, displayShiftStart, (
                TimeOfDay newTime,
              ) {
                _onTimeChanged(
                  ActualDayTime(
                    isModifiedWeekend: false, // не трогаем флаги выходных
                    hasTimeAdjustment: true,
                    shiftStart: newTime,
                    shiftEnd: _localActualShiftEndTime,
                    breakStart: _localActualBreakStartTime,
                    breakEnd: _localActualBreakEndTime,
                  ),
                );
              })
            : null,
        fontSize: _calculateTextSize(context) * 1.1,
      ),
      const SizedBox(height: _uniformSpacing * 0.5),
      _buildTimeItem(
        context,
        AppLocalizations.of(context)!.shiftEnd,
        _formatTimeOfDay(displayShiftEnd),
        Theme.of(context).colorScheme.onPrimaryContainer,
        isClickable: canEdit,
        onTap: canEdit
            ? () => _showTimePicker(context, displayShiftEnd, (
                TimeOfDay newTime,
              ) {
                _onTimeChanged(
                  ActualDayTime(
                    isModifiedWeekend: false,
                    hasTimeAdjustment: true,
                    shiftStart: _localActualShiftStartTime,
                    shiftEnd: newTime,
                    breakStart: _localActualBreakStartTime,
                    breakEnd: _localActualBreakEndTime,
                  ),
                );
              })
            : null,
        fontSize: _calculateTextSize(context) * 1.1,
      ),
    ]);

    // Перерыв (если есть)
    if ((widget.breakStartTime != null || _localActualBreakStartTime != null) ||
        (widget.breakEndTime != null || _localActualBreakEndTime != null)) {
      final TimeOfDay displayBreakStart =
          _localActualBreakStartTime ??
          widget.breakStartTime ??
          const TimeOfDay(hour: 0, minute: 0);
      final TimeOfDay displayBreakEnd =
          _localActualBreakEndTime ??
          widget.breakEndTime ??
          const TimeOfDay(hour: 0, minute: 0);

      timeItems.addAll([
        const SizedBox(height: _uniformSpacing * 0.5),
        _buildTimeItem(
          context,
          AppLocalizations.of(context)!.breakStart,
          _formatTimeOfDay(displayBreakStart),
          Theme.of(context).colorScheme.onPrimaryContainer,
          isClickable: canEdit,
          onTap: canEdit
              ? () => _showTimePicker(context, displayBreakStart, (
                  TimeOfDay newTime,
                ) {
                  _onTimeChanged(
                    ActualDayTime(
                      isModifiedWeekend: false,
                      hasTimeAdjustment: true,
                      shiftStart: _localActualShiftStartTime,
                      shiftEnd: _localActualShiftEndTime,
                      breakStart: newTime,
                      breakEnd: _localActualBreakEndTime,
                    ),
                  );
                })
              : null,
          fontSize: _calculateTextSize(context) * 1.1,
        ),
        const SizedBox(height: _uniformSpacing * 0.5),
        _buildTimeItem(
          context,
          AppLocalizations.of(context)!.breakEnd,
          _formatTimeOfDay(displayBreakEnd),
          Theme.of(context).colorScheme.onPrimaryContainer,
          isClickable: canEdit,
          onTap: canEdit
              ? () => _showTimePicker(context, displayBreakEnd, (
                  TimeOfDay newTime,
                ) {
                  _onTimeChanged(
                    ActualDayTime(
                      isModifiedWeekend: false,
                      hasTimeAdjustment: true,
                      shiftStart: _localActualShiftStartTime,
                      shiftEnd: _localActualShiftEndTime,
                      breakStart: _localActualBreakStartTime,
                      breakEnd: newTime,
                    ),
                  );
                })
              : null,
          fontSize: _calculateTextSize(context) * 1.1,
        ),
      ]);
    }

    // Живой расчёт (ежесекундный) — остаётся как есть, только передаём туда чистые времена
    timeItems.add(
      _ShiftSummaryWidget(
        actualShiftStart: _localActualShiftStartTime,
        actualShiftEnd: _localActualShiftEndTime,
        shiftStartTime: widget.shiftStartTime,
        shiftEndTime: widget.shiftEndTime,
        breakStart: _localActualBreakStartTime ?? widget.breakStartTime,
        breakEnd: _localActualBreakEndTime ?? widget.breakEndTime,
        date: widget.date,
        normDuration: widget.shift?.normDuration ?? Duration.zero,
        hourlyRate: widget.schedule.globalHourlyRate ?? 0.0,
        nightMultiplier: widget.schedule.globalNightMultiplier ?? 1.5,
        overtimeMultiplier: widget.schedule.globalOvertimeMultiplier ?? 2.0,
        currencyCode: widget.schedule.currencyCode,
        textSize: _calculateTextSize(context),
        exchangeRateToRub: widget.schedule.globalExchangeRateToRub,
        selectedCurrencyCode: widget.selectedCurrencyCode,
        convertFromItem: widget.convertFromItem,
      ),
    );

    // Статический расчёт для WorkTableWidget (обновляется при смене времени)
    Duration wtTotal = Duration.zero;
    Duration wtNight = Duration.zero;
    Duration wtOvertime = Duration.zero;
    double wtTotalAmount = 0.0;
    double wtNightSum = 0.0;
    double wtOvertimeSum = 0.0;

    final bool shiftNotStarted = !_isShiftStarted();

    if (!isFuture && !shiftNotStarted) {
      final TimeOfDay wtShiftStart =
          _localActualShiftStartTime ??
          widget.shiftStartTime ??
          const TimeOfDay(hour: 0, minute: 0);
      final TimeOfDay wtShiftEnd =
          _localActualShiftEndTime ??
          widget.shiftEndTime ??
          const TimeOfDay(hour: 0, minute: 0);

      final wtCutToNow = _getCutToNow(wtShiftStart, wtShiftEnd, widget.date);

      // Единый расчёт через ShiftCalculator — только математика по времени
      final wtInfo = ShiftCalculator.calcDurations(
        shiftStart: wtShiftStart,
        shiftEnd: wtShiftEnd,
        breakStart: _localActualBreakStartTime ?? widget.breakStartTime,
        breakEnd: _localActualBreakEndTime ?? widget.breakEndTime,
        date: widget.date,
        normDuration: widget.shift?.normDuration ?? Duration.zero,
        cutToNow: wtCutToNow,
      );

      wtTotal = wtInfo['total']!;
      wtNight = wtInfo['night']!;
      wtOvertime = wtInfo['overtime']!;

      // Суммы (ночные и сверхурочные — как доплата, секунды → часы)
      final double hourlyRate = widget.schedule.globalHourlyRate ?? 0.0;
      final double nightMultiplier =
          widget.schedule.globalNightMultiplier ?? 1.5;
      final double overtimeMultiplier =
          widget.schedule.globalOvertimeMultiplier ?? 2.0;

      final double wtTotalHrs = wtTotal.inSeconds / 3600.0;
      final double wtNightHrs = wtNight.inSeconds / 3600.0;
      final double wtOvertimeHrs = wtOvertime.inSeconds / 3600.0;

      wtTotalAmount = wtTotalHrs * hourlyRate;
      wtNightSum = wtNightHrs * hourlyRate * (nightMultiplier - 1.0);
      wtOvertimeSum = wtOvertimeHrs * hourlyRate * (overtimeMultiplier - 1.0);
    }

    final Map<String, Duration> workTableDurationInfo = {
      'total': wtTotal,
      'night': wtNight,
      'overtime': wtOvertime,
    };
    final Map<String, double> workTableTariffSums = {
      'total': wtTotalAmount,
      'night': wtNightSum,
      'overtime': wtOvertimeSum,
    };

    // Курсы валют
    final locale = Localizations.localeOf(context).languageCode;
    final l10n = AppLocalizations.of(context)!;
    final dateForDisplay = _ratesDate ?? widget.date;
    final formattedDate = DateFormat(
      'dd.MM.yyyy',
      locale,
    ).format(dateForDisplay);

    timeItems.addAll([
      const SizedBox(height: _uniformSpacing, width: double.infinity),
      Text(
        l10n.currencyRatesOn(formattedDate),
        style: TextStyle(
          fontSize: _calculateTextSize(context),
          fontWeight: FontWeight.bold,
          color: _getCurrencyRatesHeaderColor(context),
        ),
      ),

      const SizedBox(height: _uniformSpacing, width: double.infinity),
      _buildCurrencyItem(
        context,
        'USD/RUB:',
        _currencyRates['USD']?.toStringAsFixed(2) ?? '—',
        _getCurrencyColorUSD(context),
      ),
      const SizedBox(height: _uniformSpacing, width: double.infinity),
      _buildCurrencyItem(
        context,
        'EUR/RUB:',
        _currencyRates['EUR']?.toStringAsFixed(2) ?? '—',
        _getCurrencyColorEUR(context),
      ),
    ]);

    // WorkTableWidget
    timeItems.add(
      WorkTableWidget(
        date: widget.date,
        initialItems: filteredWorks,
        onDataChanged: (updatedWorks) {
          widget.onWorkItemsChanged?.call(updatedWorks);
        },
        dayCardDurationInfo: workTableDurationInfo,
        dayCardTariffSums: workTableTariffSums,
        isEditable: canEdit,
        onSaveTime: () {},

        // ✅ Курс из расписания DayCard — поле exchangeRateToRub не нужно
        exchangeRateToRub: widget.schedule.globalExchangeRateToRub,
        selectedCurrencyCode: widget.selectedCurrencyCode,
        convertFromItem: widget.convertFromItem,
      ),
    );

    timeItems.add(
      const SizedBox(height: _uniformSpacing, width: double.infinity),
    );

    return Padding(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: timeItems,
      ),
    );
  }

  Color _getCurrencyRatesHeaderColor(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    if (brightness == Brightness.dark) {
      return Colors.grey[300]!; // светлый серый на тёмном фоне
    } else {
      return Colors.grey[800]!; // тёмный серый на светлом фоне
    }
  }

  Color _getCurrencyColorUSD(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    if (brightness == Brightness.dark) {
      return Colors.green[200]!; // Светлый зелёный для тёмной темы
    } else {
      return Colors.green[700]!; // Тёмный зелёный для светлой темы
    }
  }

  Color _getCurrencyColorEUR(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    if (brightness == Brightness.dark) {
      return Colors.purple[200]!; // Светлый фиолетовый для тёмной темы
    } else {
      return Colors.purple[700]!; // Тёмный фиолетовый для светлой темы
    }
  }

  Widget _buildCurrencyItem(
    BuildContext context,
    String label,
    String rate,
    Color color,
  ) {
    final calculatedFontSize = _calculateTextSize(context);
    final finalFontSize = calculatedFontSize;

    return Row(
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: finalFontSize,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          rate,
          style: TextStyle(
            fontSize: finalFontSize,
            color: _getTextOnBackgroundColor(
              context,
            ), // Цвет текста, зависящий от темы
          ),
        ),
      ],
    );
  }

  Color _getTextOnBackgroundColor(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    if (brightness == Brightness.dark) {
      return Colors.grey[300]!; // Светлый серый для тёмной темы
    } else {
      return Colors.grey[800]!; // Тёмный серый для светлой темы
    }
  }

  /// Создаёт отдельный элемент времени (смена или перерыв)
  Widget _buildTimeItem(
    BuildContext context,
    String label,
    String time,
    Color color, {
    bool isClickable = false,
    VoidCallback? onTap,
    double? fontSize,
  }) {
    final calculatedFontSize = _calculateTextSize(context);
    final finalFontSize = fontSize ?? calculatedFontSize;
    final canEdit = _canEditTime();
    final effectiveIsClickable = isClickable && canEdit;

    // Цвет подписи — из темы
    final labelColor = Theme.of(context).colorScheme.onSurface;
    // Цвет времени — кликабельное/не кликабельное
    final timeColor = effectiveIsClickable ? Colors.blue : Colors.grey[500];

    return GestureDetector(
      onTap: effectiveIsClickable ? onTap : null,
      behavior: effectiveIsClickable
          ? HitTestBehavior.opaque
          : HitTestBehavior.translucent,
      child: RichText(
        text: TextSpan(
          style: TextStyle(
            fontSize: finalFontSize,
            color: labelColor,
            fontWeight: FontWeight.bold,
          ),
          children: [
            TextSpan(text: label),
            TextSpan(
              text: '  ', // разделитель, чтобы было читаемо
              style: TextStyle(color: labelColor),
            ),
            TextSpan(
              text: time,
              style: TextStyle(
                color: timeColor,
                fontWeight: effectiveIsClickable ? FontWeight.w600 : null,
              ),
            ),
          ],
        ),
        textAlign: TextAlign.start,
        softWrap: true,
        overflow: TextOverflow.visible,
        maxLines: null,
        textWidthBasis: TextWidthBasis.longestLine,
      ),
    );
  }

  Future<void> _showTimePicker(
    BuildContext context,
    TimeOfDay? initialTime,
    void Function(TimeOfDay) onTimeSelected,
  ) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: initialTime ?? const TimeOfDay(hour: 8, minute: 0),
      initialEntryMode: TimePickerEntryMode.dial,
      builder: (BuildContext context, Widget? child) {
        final colorScheme = Theme.of(context).colorScheme;

        return Theme(
          data: Theme.of(context).copyWith(
            // Только dialogTheme — этого достаточно для серого фона
            dialogTheme: DialogThemeData(
              backgroundColor: colorScheme
                  .surface, // светло‑серый в светлой теме, тёмно‑серый в тёмной
            ),
            // УБРАЛИ ошибочную строку с PageTransitionsTheme.of(context)
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      onTimeSelected(picked);
    }
  }

  /// Форматирует TimeOfDay в строку ЧЧ:ММ с ведущими нулями
  String _formatTimeOfDay(TimeOfDay time) {
    int adjustedMinute = time.minute;
    int adjustedHour = time.hour;

    // Корректируем минуты
    if (adjustedMinute >= 60) {
      adjustedHour += adjustedMinute ~/ 60;
      adjustedMinute = adjustedMinute % 60;
    } else if (adjustedMinute < 0) {
      adjustedHour--;
      adjustedMinute += 60;
    }

    // Корректируем часы (24‑часовой формат)
    adjustedHour = adjustedHour % 24;
    if (adjustedHour < 0) adjustedHour += 24;

    return '${adjustedHour.toString().padLeft(2, '0')}:${adjustedMinute.toString().padLeft(2, '0')}';
  }

  double _getBottomPadding(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final orientation = MediaQuery.of(context).orientation;

    // Базовый отступ: 8 % от высоты экрана
    double basePadding = screenHeight * 0.08;

    // Корректировка по ориентации
    if (orientation == Orientation.landscape) {
      basePadding *= 0.7; // Уменьшаем в альбомной ориентации
    }

    // Ограничения: минимум 40 px, максимум 80 px
    return basePadding.clamp(40.0, 80.0);
  }

  double _calculateLeftPadding(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final screenWidth = mediaQuery.size.width;

    // Базовый отступ: 2 % от ширины экрана
    double basePadding = screenWidth * 0.02;

    // Учёт масштабирования текста
    basePadding *= mediaQuery.textScaler.scale(14.0) / 14.0;

    return basePadding.clamp(14.0, 20.0);
  }

  double _calculateVerticalSpacing(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final screenWidth = mediaQuery.size.width;
    final textScaleFactor = mediaQuery.textScaler.scale(14.0) / 14.0;
    final orientation = screenWidth > mediaQuery.size.height
        ? Orientation.landscape
        : Orientation.portrait;

    // Базовый отступ: 8 px с учётом масштабирования
    double baseSpacing = 8.0 * textScaleFactor;

    // Корректировка по ширине экрана
    if (screenWidth < 360) {
      baseSpacing *= 0.8; // Уменьшаем на 20 % для очень маленьких экранов
    } else if (screenWidth < 400) {
      baseSpacing *= 0.9; // Уменьшаем на 10 % для маленьких экранов
    }

    // Увеличение в альбомной ориентации
    if (orientation == Orientation.landscape) {
      baseSpacing *= 1.1; // Увеличиваем на 10 %
    }

    return baseSpacing.clamp(6.0, 20.0);
  }

  double _getDialogWidth(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final orientation = MediaQuery.of(context).orientation;

    if (orientation == Orientation.landscape) {
      // В альбомной ориентации оставляем больше места: экран − 64 px (по 32 px с каждой стороны)
      return screenWidth - 64;
    } else {
      // В портретной — фиксированная ширина 380 px, но она будет ограничена SafeArea + minimum
      return 380;
    }
  }

  String _formatDate(BuildContext context, DateTime date) {
    final isToday = _isShiftActiveNow();

    final locale = Localizations.localeOf(context).languageCode;

    // Дата: 9 апреля 2026 / 9 April 2026 и т.д.
    final dateFormatter = DateFormat('d MMMM yyyy', locale);
    final formattedDate = dateFormatter.format(date);

    // День недели: четверг / Thursday / Donnerstag (без принудительного lowerCase)
    final dayOfWeek = DateFormat.EEEE(locale).format(date);

    final l10n = AppLocalizations.of(context)!;

    String shiftStatus;
    if (widget.shift?.type == 0) {
      shiftStatus = l10n.weekend;
    } else if (widget.shift != null) {
      // shiftNumber должен быть параметризованным: "Смена {shiftType}"
      shiftStatus = l10n.shiftNumber(widget.shift!.type);
    } else {
      shiftStatus = l10n.workingDay;
    }

    final mainPart = '$formattedDate $dayOfWeek — $shiftStatus';

    String finalStatus;
    if (widget.isHoliday && widget.holidayName != null) {
      finalStatus = '$mainPart — ${widget.holidayName!}';
    } else {
      finalStatus = mainPart;
    }

    return isToday ? '${l10n.today}\n$finalStatus' : finalStatus;
  }

  double _calculateTextSize(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final screenWidth = mediaQuery.size.width;

    // База с учётом системного масштабирования текста
    double baseSize = 14.0 * mediaQuery.textScaler.scale(14.0) / 14.0;

    // Масштаб по ширине экрана относительно эталонных 380 dp
    final ratio = screenWidth / 380.0;
    baseSize *= ratio;

    // Увеличение в альбомной ориентации (можно убрать, если не нужно)
    if (screenWidth > mediaQuery.size.height) {
      baseSize *= 1.1;
    }

    // 11 dp — читаемый минимум на узких экранах, 22 — потолок на планшетах
    return baseSize.clamp(11.0, 22.0);
  }

  TextStyle _getDateTextStyle(BuildContext context) {
    final fontSize = _calculateTextSize(context);

    Color textColor;
    FontWeight fontWeight = FontWeight.normal;

    if (widget.isHoliday) {
      textColor = Colors.red; // Красный цвет для праздников
      fontWeight = FontWeight.bold; // Жирный шрифт для праздников
    } else if (widget.isWeekend) {
      textColor = Colors.red; // Красный цвет для выходных
      fontWeight = FontWeight.normal; // Обычный шрифт для выходных
    } else {
      textColor = _getDefaultTextColor(context); // Цвет текста по умолчанию
    }

    return TextStyle(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: textColor,
    );
  }
}

class _ShiftSummaryWidget extends StatefulWidget {
  final TimeOfDay? actualShiftStart;
  final TimeOfDay? actualShiftEnd;
  final TimeOfDay? shiftStartTime;
  final TimeOfDay? shiftEndTime;
  final TimeOfDay? breakStart;
  final TimeOfDay? breakEnd;
  final DateTime date;
  final Duration normDuration;
  final double hourlyRate;
  final double nightMultiplier;
  final double overtimeMultiplier;

  final String? currencyCode;
  final double textSize;

  // ✅ Данные для конвертации (как в _formatDisplayText)
  final double exchangeRateToRub;
  final String selectedCurrencyCode;
  final double Function(double, double, String, DateTime)? convertFromItem;

  const _ShiftSummaryWidget({
    required this.actualShiftStart,
    required this.actualShiftEnd,
    required this.shiftStartTime,
    required this.shiftEndTime,
    this.breakStart,
    this.breakEnd,
    required this.date,
    required this.normDuration,
    required this.hourlyRate,
    required this.nightMultiplier,
    required this.overtimeMultiplier,
    this.currencyCode = 'RUB',
    required this.textSize,
    // ❌ УДАЛЕНО: currencySymbol
    required this.exchangeRateToRub,
    required this.selectedCurrencyCode,
    this.convertFromItem,
  });

  @override
  State<_ShiftSummaryWidget> createState() => _ShiftSummaryWidgetState();
}

class _ShiftSummaryWidgetState extends State<_ShiftSummaryWidget> {
  Timer? _updateTimer; // ✅ тик каждую секунду

  bool _needsLiveUpdate() {
    final now = DateTime.now();

    // Будущие даты — тикать незачем
    if (widget.date.isAfter(now)) return false;

    // Смена не началась — тикать незачем
    final TimeOfDay start =
        widget.actualShiftStart ??
        widget.shiftStartTime ??
        const TimeOfDay(hour: 0, minute: 0);
    if (start.hour == 0 && start.minute == 0) return false;
    if (!ShiftCalculator.isShiftStarted(start, widget.date)) return false;

    return true;
  }

  @override
  void initState() {
    super.initState();
    _updateTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _needsLiveUpdate()) setState(() {});
    });
  }

  @override
  void dispose() {
    _updateTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final isFuture = widget.date.isAfter(now);

    final TimeOfDay start =
        widget.actualShiftStart ??
        widget.shiftStartTime ??
        const TimeOfDay(hour: 0, minute: 0);
    final TimeOfDay end =
        widget.actualShiftEnd ??
        widget.shiftEndTime ??
        const TimeOfDay(hour: 0, minute: 0);

    final bool notStarted = !ShiftCalculator.isShiftStarted(start, widget.date);

    Duration totalDur = Duration.zero;
    Duration nightDur = Duration.zero;
    Duration overtimeDur = Duration.zero;
    Map<String, double> amounts = {'total': 0.0, 'night': 0.0, 'overtime': 0.0};

    if (!isFuture && !notStarted) {
      final cutToNow = ShiftCalculator.getCutToNow(start, end, widget.date);
      final info = ShiftCalculator.calcDurations(
        shiftStart: start,
        shiftEnd: end,
        breakStart: widget.breakStart,
        breakEnd: widget.breakEnd,
        date: widget.date,
        normDuration: widget.normDuration,
        cutToNow: cutToNow,
      );

      totalDur = info['total'] ?? Duration.zero;
      nightDur = info['night'] ?? Duration.zero;
      overtimeDur = info['overtime'] ?? Duration.zero;

      amounts = ShiftCalculator.calcAmounts(
        durations: info,
        hourlyRate: widget.hourlyRate,
        nightMultiplier: widget.nightMultiplier,
        overtimeMultiplier: widget.overtimeMultiplier,
      );
    }

    final l10n = AppLocalizations.of(context)!;

    // --- КОНВЕРТАЦИЯ И ФОРМАТИРОВАНИЕ (как в _formatDisplayText) ---
    final double totalAmount = amounts['total'] ?? 0.0;
    final double nightAmount = amounts['night'] ?? 0.0;
    final double overtimeAmount = amounts['overtime'] ?? 0.0;

    // ✅ Конвертация — та же формула, что в _formatDisplayText
    double convert(double amount) => widget.convertFromItem != null
        ? widget.convertFromItem!(
            amount,
            widget.exchangeRateToRub,
            widget.selectedCurrencyCode,
            widget.date, // ✅ дата строки таблицы работ
          )
        : amount;

    // ✅ Символ вычисляем из валюты отображения — единая точка истины
    final String symbol = Schedule.getCurrencySymbol(
      widget.selectedCurrencyCode,
    );

    final fmt = NumberFormat.currency(
      locale: Localizations.localeOf(context).toString(),
      symbol: symbol,
      decimalDigits: 2,
    );

    final formattedTotal = fmt.format(convert(totalAmount));
    final formattedNight = fmt.format(convert(nightAmount));
    final formattedOvertime = fmt.format(convert(overtimeAmount));

    return Padding(
      padding: const EdgeInsets.only(top: 4.0),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const ClampingScrollPhysics(),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${l10n.workHoursLabel}: ${ShiftCalculator.fmtDur(totalDur)} (${ShiftCalculator.fmtDur(nightDur)}) (${ShiftCalculator.fmtDur(overtimeDur)})',
                style: TextStyle(
                  fontSize: widget.textSize,
                  fontWeight: FontWeight.normal,
                  color: Colors.grey[600],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                softWrap: false,
              ),
              const SizedBox(height: 1.5),
              Text(
                '${l10n.tariffLabel}: $formattedTotal ($formattedNight) ($formattedOvertime)',
                style: TextStyle(
                  fontSize: widget.textSize,
                  fontWeight: FontWeight.bold,
                  color: Colors.green[700] ?? Colors.green,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                softWrap: false,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
