import 'package:mmm_app/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'utils/calendar_localizations.dart';
import 'day_card.dart';
import 'package:flutter/services.dart';
import 'widget/month_picker_grid.dart';
import 'package:mmm_app/models/actual_day_time.dart';
import 'package:mmm_app/models/work_item.dart';
import 'package:mmm_app/year_summary_table.dart';
import 'schedule.dart';
import 'shift.dart';
import '/schedule_storage.dart';
import 'services/currency_service.dart';
import 'package:intl/intl.dart';
import 'package:mmm_app/premium_service.dart';

// Основные размеры
const double kCalendarWidth = 380.0; // Фиксированная ширина календаря — 380 px
const EdgeInsets kCellPadding = EdgeInsets.all(2); // Отступы вокруг ячеек
const double kCellBorderRadius =
    50.0; // Радиус скругления — полностью круглые ячейки

const List<Map<String, String>> kCurrencies = [
  {'code': 'RUB', 'symbol': '₽'},
  {'code': 'USD', 'symbol': '\$'},
  {'code': 'EUR', 'symbol': '€'},
];

// Праздничные дни (все официальные выходные в РФ на 2024 год)
final List<DateTime> kHolidays = [
  DateTime(2024, 1, 1), // Новый год
  DateTime(2024, 1, 2), // Новогодние каникулы
  DateTime(2024, 1, 3), // Новогодние каникулы
  DateTime(2024, 1, 4), // Новогодние каникулы
  DateTime(2024, 1, 5), // Новогодние каникулы
  DateTime(2024, 1, 6), // Новогодние каникулы
  DateTime(2024, 1, 7), // Рождество Христово
  DateTime(2024, 1, 8), // Новогодние каникулы
  DateTime(2024, 2, 23), // День защитника Отечества
  DateTime(2024, 3, 8), // Международный женский день
  DateTime(2024, 5, 1), // Праздник Весны и Труда
  DateTime(2024, 5, 9), // День Победы
  DateTime(2024, 6, 12), // День России
  DateTime(2024, 11, 4), // День народного единства
];

// Константы цветов
const Color kTodayColor = Colors.red;
const Color kSelectedColor = Colors.blue;
const Color kDefaultTextColor = Colors.black;
const Color kWeekdayTextColor = Colors.grey;
const Color kWeekendTextColor = Colors.red; // красный для выходных
const Color kHolidayTextColor = Colors.red; // красный для праздников
const Color kEmptyCellColor = Colors.transparent;
const Color kWeekdaysBackgroundColorLight = Colors.white;
const Color kWeekdaysBackgroundColorDark = Color(0xFF424242);

// ignore: deprecated_member_use
final Color kWorkdayColor = Colors.green.withOpacity(0.1);
// ignore: deprecated_member_use
final Color kWeekendColor = Colors.red.withOpacity(0.1);
typedef AmountConverter =
    double Function(double amount, String from, String to);

class CustomCalendar extends StatefulWidget {
  final void Function(DateTime date, bool isDoubleClick)? onDateInteraction;
  final Widget? child;
  final void Function(int partIndex)? onPartCancel;
  final Color? scaffoldBackgroundColor;
  final ThemeMode? themeMode;
  final String selectedCurrencyCode;
  final AmountConverter convertAmount;
  final double Function(String) getCurrentRate;
  final double Function(double, double, String, DateTime) convertFromItem;
  final void Function(DateTime date, ActualDayTime newTime)?
  onActualTimeChanged;
  final bool isAlarmEnabled;
  final Function(bool) onAlarmToggled;

  const CustomCalendar({
    super.key,
    this.onDateInteraction,
    this.child,
    this.onPartCancel,
    this.scaffoldBackgroundColor,
    this.themeMode,
    required this.selectedCurrencyCode,
    required this.convertAmount,
    required this.getCurrentRate,
    required this.convertFromItem,
    this.onActualTimeChanged,
    required this.isAlarmEnabled,
    required this.onAlarmToggled,
  });

  @override
  State<CustomCalendar> createState() => _CustomCalendarState();
}

class _CustomCalendarState extends State<CustomCalendar> {
  TextEditingController? _localMinutesController;
  bool _isLoadingSchedule = true;
  bool _areActionsVisible = true;
  late DateTime _currentMonth;
  final List<WorkItem> _monthWorks = [];

  final ScheduleStorage _storage = ScheduleStorage();

  ActualDayTime? _getActualTimeForDate(DateTime date) {
    if (_schedule.actualDayTimes == null) return null;

    final key = DateTime(date.year, date.month, date.day);
    return _schedule.actualDayTimes![key];
  }

  DateTime normalizeDate(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  @override
  void initState() {
    super.initState();
    _currentMonth = normalizeDate(DateTime.now());
    _loadLastSavedRateDate();
    _loadSavedSchedule();
  }

  DateTime _lastSavedRateDate = DateTime.now(); // фолбэк до первой загрузки

  Future<void> _loadLastSavedRateDate() async {
    await CachedRates.ensureLoaded();
    final date = CachedRates.getLastSavedRateDate();
    if (mounted && date != null) {
      setState(() => _lastSavedRateDate = date);
    }
  }

  Future<void> _loadSavedSchedule() async {
    setState(() {
      _isLoadingSchedule = true;
    });

    try {
      final savedSchedule = await _storage.loadSchedule();
      if (!mounted) {
        return; // обязательно: защита от setState на удалённом виджете
      }

      if (savedSchedule != null && savedSchedule.shifts.isNotEmpty) {
        var tempSchedule = savedSchedule;

        // Нормализация ключей: приводим все даты к виду «день без времени»
        if (tempSchedule.actualDayTimes != null) {
          tempSchedule.actualDayTimes = {
            for (final e in tempSchedule.actualDayTimes!.entries)
              DateTime(e.key.year, e.key.month, e.key.day): e.value,
          };
        }

        // Очистка «мусорных» записей (совпадающих с планом)
        if (tempSchedule.actualDayTimes != null) {
          final keysToRemove = <DateTime>[];
          tempSchedule.actualDayTimes!.forEach((date, actual) {
            final shift = tempSchedule.getShiftForDate(date);
            if (shift == null) return;

            final bool isDifferent =
                !_timesEqual(actual.shiftStart, shift.startTime) ||
                !_timesEqual(actual.shiftEnd, shift.endTime) ||
                !_timesEqual(actual.breakStart, shift.breakStart) ||
                !_timesEqual(actual.breakEnd, shift.breakEnd);

            if (!isDifferent) {
              keysToRemove.add(DateTime(date.year, date.month, date.day));
            }
          });

          for (final key in keysToRemove) {
            tempSchedule.actualDayTimes!.remove(key);
          }

          if (tempSchedule.actualDayTimes!.isEmpty) {
            tempSchedule.actualDayTimes = null;
          }
        }

        setState(() {
          _schedule = tempSchedule;
          _updateNextAvailableDate();

          for (final shift in _schedule.shifts) {
            shift.isAlarmEnabled = widget.isAlarmEnabled;
          }

          _isCyclicMode = true;
          _cycleLength = _schedule.totalDays;
          _areActionsVisible = false;
        });
      } else {
        setState(() {
          _schedule = Schedule();
          _nextAvailableDate = null;
          _isCyclicMode = false;
          _cycleLength = 0;
          _areActionsVisible = true;
        });
      }
    } catch (_) {
      // Тихо сбрасываем на пустой график — без логов и лишних проверок
      if (!mounted) return;
      setState(() {
        _schedule = Schedule();
        _nextAvailableDate = null;
        _isCyclicMode = false;
        _cycleLength = 0;
        _areActionsVisible = true;
      });
    } finally {
      // ignore: control_flow_in_finally
      if (!mounted) return;
      setState(() {
        _isLoadingSchedule = false;
      });
    }
  }

  @override
  void didUpdateWidget(covariant CustomCalendar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_isLoadingSchedule) return; // <-- важно

    if (oldWidget.isAlarmEnabled != widget.isAlarmEnabled) {
      if (_schedule.shifts.isNotEmpty) {
        for (final shift in _schedule.shifts) {
          shift.isAlarmEnabled = widget.isAlarmEnabled;
        }
        _saveSchedule();
      }
    }
  }

  Schedule _schedule = Schedule();
  DateTime? _nextAvailableDate; // следующая доступная дата
  int? _pendingShiftType;

  int _doubleClickCount = 0; // счётчик двойных кликов по подсвеченной дате
  DateTime?
  _lastDoubleClickedDate; // последняя дата, по которой был двойной клик
  bool _isWaitingForHolidayConfirmation =
      false; // флаг ожидания подтверждения выходного

  bool _isCyclicMode = false; // флаг циклического режима
  int _cycleLength = 0; // длина цикла в днях

  // Глобальные настройки

  // Геттеры

  Future<void> _updateActualTimeForDate(
    DateTime date,
    ActualDayTime? newTime,
  ) async {
    final key = normalizeDate(date);
    final shift = _schedule.getShiftForDate(date);

    // 1. Явный сброс (пользователь нажал «очистить» или логика передала null)
    if (newTime == null) {
      _schedule.actualDayTimes?.remove(key);
      if (_schedule.actualDayTimes?.isEmpty == true) {
        _schedule.actualDayTimes = null;
      }
      await _storage.saveSchedule(_schedule.toJson());
      setState(() {});
      scheduleVersionNotifier.value++;
      return;
    }

    // Если смены нет вообще — просто сохраняем (или удаляем, если все поля null)
    if (shift == null) {
      bool allNull =
          newTime.shiftStart == null &&
          newTime.shiftEnd == null &&
          newTime.breakStart == null &&
          newTime.breakEnd == null;

      if (allNull) {
        _schedule.actualDayTimes?.remove(key);
        if (_schedule.actualDayTimes?.isEmpty == true) {
          _schedule.actualDayTimes = null;
        }
      } else {
        _schedule.actualDayTimes ??= {};
        _schedule.actualDayTimes![key] = newTime;
      }

      await _storage.saveSchedule(_schedule.toJson());
      setState(() {});
      scheduleVersionNotifier.value++;
      return;
    }

    // 2. Есть смена — проверяем отличия ТОЛЬКО по заполненным полям
    bool hasRealDifference = false;

    if (newTime.shiftStart != null) {
      hasRealDifference |= !_timesEqual(newTime.shiftStart, shift.startTime);
    }
    if (newTime.shiftEnd != null) {
      hasRealDifference |= !_timesEqual(newTime.shiftEnd, shift.endTime);
    }
    if (newTime.breakStart != null) {
      hasRealDifference |= !_timesEqual(newTime.breakStart, shift.breakStart);
    }
    if (newTime.breakEnd != null) {
      hasRealDifference |= !_timesEqual(newTime.breakEnd, shift.breakEnd);
    }

    // Если ни одно из введённых полей не отличается от плана — считаем это сбросом
    if (!hasRealDifference) {
      // Совпадает с графиком -> УДАЛЯЕМ запись
      _schedule.actualDayTimes?.remove(key);
      if (_schedule.actualDayTimes?.isEmpty == true) {
        _schedule.actualDayTimes = null;
      }
    } else {
      // Есть реальные отличия -> СОХРАНЯЕМ
      _schedule.actualDayTimes ??= {};
      _schedule.actualDayTimes![key] = newTime;
    }

    await _storage.saveSchedule(_schedule.toJson());
    setState(() {});
    scheduleVersionNotifier.value++;
  }

  // Методы сохранения — вставляем здесь

  List<DateTime> _getDaysForMonth(DateTime month) {
    final lastDayOfMonth = DateTime(month.year, month.month + 1, 0);
    final daysInMonth = lastDayOfMonth.day;

    final List<DateTime> days = [];
    for (int day = 1; day <= daysInMonth; day++) {
      days.add(DateTime(month.year, month.month, day));
    }
    return days;
  }

  int _getEmptyCellsBeforeFirst(DateTime month) {
    final firstDay = DateTime(month.year, month.month, 1);
    return firstDay.weekday - 1; // Понедельник (1) → 0 пустых ячеек
  }

  void _selectDate(DateTime date) {
    _resetCyclicMode(); // сброс цикличности перед редактированием

    setState(() {
      if (_schedule.startDate == null) {
        _schedule.startDate = date;
        final color = _getShiftColor(1);
        _schedule.shifts.add(Shift(1, color));
        _schedule.setShiftColor(1, color); // Сохраняем цвет для типа смены 1
        _schedule.totalDays = 1;
        _nextAvailableDate = date.add(const Duration(days: 1));
        _pendingShiftType = null;
        _resetDoubleClickState();
      } else if (_nextAvailableDate != null &&
          _isSameDay(date, _nextAvailableDate!)) {
        if (_pendingShiftType != null) {
          if (_pendingShiftType == 0) {
            // Выходной день — серый цвет с прозрачностью
            // ignore: deprecated_member_use
            final holidayColor = Colors.grey.withOpacity(0.3);
            _schedule.shifts.add(Shift(0, holidayColor));
            _schedule.setShiftColor(
              0,
              holidayColor,
            ); // Сохраняем цвет для выходных
          } else {
            if (_schedule.getWorkShiftCount() >= 6) {
              _showError(AppLocalizations.of(context)!.shiftLimitReached);
              return;
            }
            final shiftColor = _getShiftColor(_pendingShiftType!);
            _schedule.shifts.add(Shift(_pendingShiftType!, shiftColor));
            _schedule.setShiftColor(
              _pendingShiftType!,
              shiftColor,
            ); // Сохраняем выбранный цвет
          }
          _pendingShiftType = null;
          _resetDoubleClickState();
        } else {
          final lastShift = _schedule.shifts.last;
          lastShift.count++;
        }
        _schedule.totalDays++;
        _nextAvailableDate = date.add(const Duration(days: 1));
      }
    });
  }

  void _resetDoubleClickState() {
    _doubleClickCount = 0;
    _lastDoubleClickedDate = null;
    _isWaitingForHolidayConfirmation = false; // сбрасываем флаг
  }

  void _resetCyclicMode() {
    if (_isCyclicMode) {
      setState(() {
        _isCyclicMode = false;
        _cycleLength = 0;
        _areActionsVisible = true; // <-- обязательно: показываем кнопки снова
      });
    }
  }

  void _changeShiftType(DateTime date) {
    setState(() {
      // Проверяем, что дата — следующая доступная
      if (_nextAvailableDate == null ||
          !_isSameDay(date, _nextAvailableDate!)) {
        return;
      }

      // Если уже ждём подтверждения выходного, игнорируем дальнейшие двойные клики
      if (_isWaitingForHolidayConfirmation) {
        _showError(AppLocalizations.of(context)!.holidayAlreadySelected);

        return;
      }

      // Если это тот же день, что и предыдущий двойной клик — увеличиваем счётчик
      if (_lastDoubleClickedDate != null &&
          _isSameDay(date, _lastDoubleClickedDate!)) {
        _doubleClickCount++;
      } else {
        // Иначе сбрасываем счётчик и запоминаем дату
        _doubleClickCount = 1;
        _lastDoubleClickedDate = date;
      }

      // Определяем действие по счётчику (максимум 2 клика)
      switch (_doubleClickCount) {
        case 1:
          // Находим последнюю РАБОЧУЮ смену (не выходной)
          Shift? lastWorkShift;
          for (int i = _schedule.shifts.length - 1; i >= 0; i--) {
            if (_schedule.shifts[i].type != 0) {
              lastWorkShift = _schedule.shifts[i];
              break;
            }
          }

          if (lastWorkShift != null) {
            // Берём тип последней рабочей смены и прибавляем 1 с циклом
            _pendingShiftType = (lastWorkShift.type % 6) + 1;
          } else {
            // Если рабочих смен не было, начинаем с типа 1
            _pendingShiftType = 1;
          }
          break;
        case 2:
          // Второй двойной клик — выходной
          _pendingShiftType = 0; // 0 — код для выходного
          _isWaitingForHolidayConfirmation =
              true; // устанавливаем флаг ожидания
          break;
        default:
          _showError(AppLocalizations.of(context)!.maxDoubleClicksReached);
          break;
      }
    });
  }

  void _handlePartCancel(int partIndex) {
    _resetCyclicMode();
    setState(() {
      final newNextDate = _schedule.undoLastAction();
      _nextAvailableDate = newNextDate;
      _resetDoubleClickState();

      // 👇 Если график полностью очищен — сбрасываем флаг подсказки
      if (_schedule.startDate == null) {
        // 👇 ВАЖНО: очищаем JSON-файл, так как данных больше нет
        ScheduleStorage()
            .clearSchedule(); // или .saveSchedule([]) — зависит от твоего API
      }
    });
  }

  void _changeMonth(int delta) {
    setState(() {
      _currentMonth = DateTime(_currentMonth.year, _currentMonth.month + delta);
    });
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  bool _isWeekend(DateTime day) {
    final weekday = day.weekday;
    return weekday == 6 || weekday == 7; // Суббота или воскресенье
  }

  bool _isHoliday(DateTime day) {
    final isHoliday = kHolidays.any(
      (holiday) => holiday.month == day.month && holiday.day == day.day,
    );

    return isHoliday;
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Color _getShiftColor(int type) {
    const colors = [
      Colors.blue,
      Colors.green,
      Colors.orange,
      Colors.purple,
      Colors.pink,
      Colors.teal,
    ];
    // Для выходных возвращаем серый (будет переопределён в календаре)
    if (type == 0) return Colors.grey;
    // Проверяем, что тип в допустимом диапазоне
    if (type < 1 || type > colors.length) {
      return Colors.grey;
    }
    return colors[type - 1];
  }

  double _getAdaptiveFontSize(BuildContext context, double baseSize) {
    final screenWidth = MediaQuery.of(context).size.width;
    final baseWidth = 360.0;
    final ratio = screenWidth / baseWidth;
    final calculatedSize = baseSize * ratio;
    return calculatedSize.clamp(10.0, 20.0);
  }

  List<Widget> _buildColoredShiftParts(List<String> shiftParts) {
    final List<Widget> widgets = [];

    for (int i = 0; i < shiftParts.length; i++) {
      // Получаем тип смены по индексу (i + 1)
      final shiftType = i + 1;
      // Берём цвет из Schedule
      final color = _schedule.getShiftColor(shiftType);

      widgets.add(
        Text(
          shiftParts[i],
          style: TextStyle(
            fontSize: _getAdaptiveFontSize(context, 14.0),
            fontWeight: FontWeight.normal,
            color: color,
          ),
        ),
      );

      if (i < shiftParts.length - 1) {
        widgets.add(
          Text(
            '+',
            style: TextStyle(
              fontSize: _getAdaptiveFontSize(context, 14.0),
              fontWeight: FontWeight.normal,
              color:
                  Theme.of(context).textTheme.bodyLarge?.color ?? Colors.black,
            ),
          ),
        );
      }
    }

    return widgets;
  }

  TextStyle _getDayTextStyle(BuildContext context) => TextStyle(
    fontSize: _getAdaptiveFontSize(context, 14),
    color: kDefaultTextColor,
  );

  TextStyle _getHeaderTextStyle(BuildContext context) => TextStyle(
    fontSize: _getAdaptiveFontSize(context, 18),
    fontWeight: FontWeight.bold,
  );

  TextStyle _getDialogTitleStyle(BuildContext context) => TextStyle(
    fontSize: _getAdaptiveFontSize(context, 18), // базовый размер 18 px
    fontWeight: FontWeight.bold,
    color: Theme.of(context).textTheme.headlineMedium?.color ?? Colors.black,
  );

  void _onPartTap(int index) {
    // Проверяем, что индекс соответствует последнему элементу
    if (index == _schedule.shifts.length - 1) {
      _handlePartCancel(index);
    }
  }

  void _showSettingsDialog(DateTime date, Shift shift) {
    if (shift.type == 0) {
      // Не показываем диалог для выходных
      _showError(AppLocalizations.of(context)!.weekendSettingsUnavailable);
      return;
    }

    showDialog(
      context: context,
      builder: (context) => _buildSettingsDialog(context, shift.type),
    );
  }

  String _normalizeDecimalInput(String input) {
    // Удаляем все символы, кроме цифр, точки и запятой
    final String cleaned = input.replaceAll(RegExp(r'[^0-9.,]'), '');

    // Заменяем запятые на точки
    final String withDots = cleaned.replaceAll(',', '.');

    // Оставляем только первую точку (предотвращаем несколько разделителей)
    final List<String> parts = withDots.split('.');
    if (parts.length > 2) {
      return '${parts[0]}.${parts.sublist(1).join()}';
    }

    // Ограничиваем один знак после запятой
    if (parts.length == 2 && parts[1].length > 1) {
      return '${parts[0]}.${parts[1].substring(0, 1)}';
    }

    return withDots;
  }

  Widget _buildTimePicker(
    BuildContext context,
    String label,
    ValueNotifier<TimeOfDay?> timeNotifier, // ← нотификатор вместо значения
    Function(TimeOfDay?) onTimeSelected,
    Function(int?) onNotificationMinutesChanged,
    int? initialNotificationMinutes,
    TextEditingController? minutesController,
    FocusNode? minutesFocusNode,
  ) {
    final brightness = Theme.of(context).brightness;
    final borderColor = brightness == Brightness.dark
        ? Colors.white
        : Colors.black;

    final controller =
        minutesController ??
        (_localMinutesController ??= TextEditingController());

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          flex: 3,
          child: Text(
            label,
            style: TextStyle(fontSize: _getAdaptiveFontSize(context, 10)),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 3,
          child: GestureDetector(
            onTap: () async {
              final currentTime = timeNotifier.value ?? TimeOfDay.now();

              final TimeOfDay? newTime = await showTimePicker(
                context: context,
                initialTime: currentTime,
              );

              if (newTime != null) {
                timeNotifier.value = newTime;
                onTimeSelected(newTime);
              }
            },
            child: ValueListenableBuilder<TimeOfDay?>(
              valueListenable: timeNotifier,
              builder: (context, time, child) {
                final displayTime = time != null
                    ? time.format(context)
                    : AppLocalizations.of(context)!.selectTime;

                return Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 8,
                    horizontal: 12,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(color: borderColor, width: 1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Center(
                    child: Text(
                      displayTime,
                      style: TextStyle(
                        fontSize: _getAdaptiveFontSize(context, 10),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 2,
          child: _buildMinutesTextField(
            context: context,
            controller: controller,
            onChanged: onNotificationMinutesChanged,
          ),
        ),
      ],
    );
  }

  Widget _buildSettingsDialog(BuildContext context, int shiftType) {
    Color selectedColor = _getShiftColor(shiftType);

    // ignore: unnecessary_nullable_for_final_variable_declarations
    final Shift? shift = _schedule.shifts.cast<Shift?>().firstWhere(
      (s) => s!.type == shiftType,
      orElse: () => null,
    );

    if (shift == null) {
      return AlertDialog(
        title: Text(AppLocalizations.of(context)!.error),
        content: Text(AppLocalizations.of(context)!.shiftNotFound),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(AppLocalizations.of(context)!.ok),
          ),
        ],
      );
    }

    // Контроллеры
    final TextEditingController minutesStartController =
        TextEditingController();
    final TextEditingController minutesEndController = TextEditingController();
    final TextEditingController minutesBreakStartController =
        TextEditingController();
    final TextEditingController minutesBreakEndController =
        TextEditingController();
    final TextEditingController rateController = TextEditingController();
    final TextEditingController nightMultiplierController =
        TextEditingController();
    final TextEditingController overtimeMultiplierController =
        TextEditingController();

    // Фокус-ноды
    final FocusNode minutesStartFocusNode = FocusNode();

    // Инициализация текста
    minutesStartController.text = shift.startNotificationMinutes != null
        ? shift.startNotificationMinutes.toString()
        : '';
    minutesEndController.text = shift.endNotificationMinutes != null
        ? shift.endNotificationMinutes.toString()
        : '';
    minutesBreakStartController.text =
        shift.breakStartNotificationMinutes != null
        ? shift.breakStartNotificationMinutes.toString()
        : '';
    minutesBreakEndController.text = shift.breakEndNotificationMinutes != null
        ? shift.breakEndNotificationMinutes.toString()
        : '';

    rateController.text = (_schedule.globalHourlyRate ?? 0.0).toStringAsFixed(
      2,
    );
    nightMultiplierController.text = (_schedule.globalNightMultiplier ?? 1.5)
        .toStringAsFixed(1);
    overtimeMultiplierController.text =
        (_schedule.globalOvertimeMultiplier ?? 1.5).toStringAsFixed(1);

    // Запрос фокуса ПОСЛЕ отрисовки
    WidgetsBinding.instance.addPostFrameCallback((_) {
      minutesStartFocusNode.requestFocus();
    });

    // ValueNotifier для времени
    final ValueNotifier<TimeOfDay?> startTimeNotifier = ValueNotifier(
      shift.startTime,
    );
    final ValueNotifier<TimeOfDay?> endTimeNotifier = ValueNotifier(
      shift.endTime,
    );
    final ValueNotifier<TimeOfDay?> breakStartNotifier = ValueNotifier(
      shift.breakStart,
    );
    final ValueNotifier<TimeOfDay?> breakEndNotifier = ValueNotifier(
      shift.breakEnd,
    );

    final ValueNotifier<String> nightHoursNotifier = ValueNotifier('');

    void updateNightHours() {
      final String newNightHours = _formatNightHoursForShift(
        shiftType,
        startTimeNotifier.value,
        endTimeNotifier.value,
        breakStartNotifier.value,
        breakEndNotifier.value,
      );
      nightHoursNotifier.value = newNightHours;
    }

    startTimeNotifier.addListener(updateNightHours);
    endTimeNotifier.addListener(updateNightHours);
    breakStartNotifier.addListener(updateNightHours);
    breakEndNotifier.addListener(updateNightHours);

    updateNightHours();

    return AlertDialog(
      insetPadding: const EdgeInsets.all(4.0),
      title: Text(
        AppLocalizations.of(context)!.shiftSettingsTitle(shiftType),
        style: _getDialogTitleStyle(context),
        textAlign: TextAlign.center,
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppLocalizations.of(context)!.timeSettings,
                  style: TextStyle(
                    fontSize: _getAdaptiveFontSize(context, 10),
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                _buildTimePicker(
                  context,
                  AppLocalizations.of(context)!.shiftStart,
                  startTimeNotifier, // ← нотификатор, без .value
                  (time) {
                    if (time != null) shift.startTime = time;
                  },
                  (minutes) {
                    shift.startNotificationMinutes = minutes;
                    _saveSchedule();
                  },
                  shift.startNotificationMinutes,
                  minutesStartController,
                  minutesStartFocusNode,
                ),
                _buildTimePicker(
                  context,
                  AppLocalizations.of(context)!.shiftEnd,
                  endTimeNotifier,
                  (time) {
                    if (time != null) shift.endTime = time;
                  },
                  (minutes) {
                    shift.endNotificationMinutes = minutes;
                    _saveSchedule();
                  },
                  shift.endNotificationMinutes,
                  minutesEndController,
                  null,
                ),
                _buildTimePicker(
                  context,
                  AppLocalizations.of(context)!.breakStart,
                  breakStartNotifier,
                  (time) {
                    if (time != null) shift.breakStart = time;
                  },
                  (minutes) {
                    shift.breakStartNotificationMinutes = minutes;
                    _saveSchedule();
                  },
                  shift.breakStartNotificationMinutes,
                  minutesBreakStartController,
                  null,
                ),
                _buildTimePicker(
                  context,
                  AppLocalizations.of(context)!.breakEnd,
                  breakEndNotifier,
                  (time) {
                    if (time != null) shift.breakEnd = time;
                  },
                  (minutes) {
                    shift.breakEndNotificationMinutes = minutes;
                    _saveSchedule();
                  },
                  shift.breakEndNotificationMinutes,
                  minutesBreakEndController,
                  null,
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  flex: 1,
                  child: _buildCurrencyTextField(
                    context,
                    rateController,
                    _schedule.globalHourlyRate ?? 0.0,
                    '₽',
                    (value) {
                      _schedule.globalHourlyRate = value;
                      _saveSchedule();
                    },
                    (rate) {
                      _schedule.globalExchangeRateToRub =
                          rate; // НОВОЕ: сохраняем курс
                      _saveSchedule();
                    },
                    widget.selectedCurrencyCode,
                  ),
                ),

                const SizedBox(width: 8),
                Expanded(
                  flex: 1,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ValueListenableBuilder<String>(
                        valueListenable: nightHoursNotifier,
                        builder: (context, nightHours, child) {
                          final bool isEmpty =
                              nightHours.isEmpty || nightHours == '00:00';
                          final String labelText = AppLocalizations.of(
                            context,
                          )!.nightHours;
                          final String placeholderText = AppLocalizations.of(
                            context,
                          )!.nightHours;

                          return InputDecorator(
                            decoration: InputDecoration(
                              labelText: isEmpty ? null : labelText,
                              labelStyle: TextStyle(
                                fontSize: _getAdaptiveFontSize(context, 10),
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: 8,
                                horizontal: 12,
                              ),
                            ),
                            child: Text(
                              isEmpty ? placeholderText : nightHours,
                              style: TextStyle(
                                fontSize: _getAdaptiveFontSize(context, 10),
                                fontWeight: FontWeight.normal,
                                color:
                                    Theme.of(
                                      context,
                                    ).textTheme.bodyLarge?.color ??
                                    Colors.black,
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  flex: 1,
                  child: _buildNumericTextField(
                    context,
                    nightMultiplierController,
                    _schedule.globalNightMultiplier ?? 1.5,
                    '',
                    (value) {
                      _schedule.globalNightMultiplier = value;
                      _saveSchedule();
                    },
                    AppLocalizations.of(context)!.nightMultiplier,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 1,
                  child: _buildNumericTextField(
                    context,
                    overtimeMultiplierController,
                    _schedule.globalOvertimeMultiplier ?? 1.5,
                    '',
                    (value) {
                      _schedule.globalOvertimeMultiplier = value;
                      _saveSchedule();
                    },
                    AppLocalizations.of(context)!.overtimeMultiplier,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppLocalizations.of(context)!.shiftColor,
                  style: TextStyle(
                    fontSize: _getAdaptiveFontSize(context, 10),
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                ColorPicker(
                  pickerColor: selectedColor,
                  onColorChanged: (color) {
                    selectedColor = color;
                  },
                  enableAlpha: false,
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            shift.startTime = startTimeNotifier.value;
            shift.endTime = endTimeNotifier.value;
            shift.breakStart = breakStartNotifier.value;
            shift.breakEnd = breakEndNotifier.value;

            _saveShiftTypeSettings(
              shiftType,
              selectedColor,
              shift.startTime,
              shift.endTime,
              shift.breakStart,
              shift.breakEnd,
              shift.startNotificationMinutes,
              shift.endNotificationMinutes,
              shift.breakStartNotificationMinutes,
              shift.breakEndNotificationMinutes,
            );

            Navigator.pop(context);
          },
          child: Text(
            AppLocalizations.of(context)!.save,
            style: const TextStyle(color: Colors.blue),
          ),
        ),
      ],
    );
  }

  String _formatNightHoursForShift(
    int shiftType,
    TimeOfDay? startTime,
    TimeOfDay? endTime,
    TimeOfDay? breakStart,
    TimeOfDay? breakEnd,
  ) {
    // Создаём временный объект Shift с текущими настройками
    final tempShift = Shift(shiftType, _getShiftColor(shiftType))
      ..startTime = startTime
      ..endTime = endTime
      ..breakStart = breakStart
      ..breakEnd = breakEnd;

    final nightMinutes = tempShift.getNightWorkMinutes();
    final hours = nightMinutes ~/ 60;
    final minutes = nightMinutes % 60;

    return '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}';
  }

  Future<void> _saveShiftTypeSettings(
    int shiftType,
    Color newColor,
    TimeOfDay? newStartTime,
    TimeOfDay? newEndTime,
    TimeOfDay? newBreakStart,
    TimeOfDay? newBreakEnd,
    int? newStartNotification,
    int? newEndNotification,
    int? newBreakStartNotification,
    int? newBreakEndNotification,
  ) async {
    setState(() {
      for (final shift in _schedule.shifts) {
        if (shift.type == shiftType) {
          shift.color = newColor;
          shift.startTime = newStartTime;
          shift.endTime = newEndTime;
          shift.breakStart = newBreakStart;
          shift.breakEnd = newBreakEnd;
          shift.startNotificationMinutes = newStartNotification;
          shift.endNotificationMinutes = newEndNotification;
          shift.breakStartNotificationMinutes = newBreakStartNotification;
          shift.breakEndNotificationMinutes = newBreakEndNotification;
        }
      }
      _schedule.setShiftColor(shiftType, newColor);
    });

    final storage = ScheduleStorage();
    await storage.saveSchedule(_schedule.toJson());
  }

  // Создаёт поле для ввода валюты
  Widget _buildCurrencyTextField(
    BuildContext context,
    TextEditingController controller,
    double hourlyRateRUB,
    String currencySymbol,
    Function(double) onChanged,
    Function(double) onRateChanged, // НОВОЕ: callback для сохранения курса
    String selectedCurrencyCode,
  ) {
    final currentCurrencyCode = widget.selectedCurrencyCode;

    final selectedCurrency = kCurrencies.firstWhere(
      (c) => c['code'] == currentCurrencyCode,
      orElse: () => {'symbol': currencySymbol, 'code': 'RUB'},
    );
    final displaySymbol = selectedCurrency['symbol'] ?? currencySymbol;

    return TextField(
      controller: controller,
      keyboardType: TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'^[\d.,]*$')),
      ],
      decoration: InputDecoration(
        labelText: AppLocalizations.of(context)!.hourlyRate,
        labelStyle: TextStyle(
          fontSize: _getAdaptiveFontSize(context, 10),
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        suffixText: displaySymbol,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(
            color: Theme.of(context).colorScheme.outline,
            width: 1.0,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(
            color: Theme.of(context).colorScheme.outline,
            width: 1.0,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(
            color: Theme.of(context).colorScheme.primary,
            width: 2.0,
          ),
        ),
        contentPadding: EdgeInsets.symmetric(vertical: 8, horizontal: 12),
        hintStyle: TextStyle(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          fontSize: _getAdaptiveFontSize(context, 10),
        ),
      ),
      style: TextStyle(
        fontSize: _getAdaptiveFontSize(context, 10),
        fontWeight: FontWeight.normal,
        color: Theme.of(context).colorScheme.onSurface,
      ),
      onChanged: (text) {
        try {
          if (text.isEmpty) {
            onChanged(0.0);
            // Вместо getCurrentRate берём курс прямо из schedule
            final currentRate = widget.convertAmount(
              1.0,
              currentCurrencyCode,
              'RUB',
            );
            onRateChanged(currentRate);
            return;
          }

          final normalizedValue = text.replaceAll(',', '.');
          final value = double.tryParse(normalizedValue);

          if (value == null) {
            final currentText = controller.text;
            if (currentText != text) {
              controller.value = TextEditingValue(
                text: currentText,
                selection: TextSelection.collapsed(offset: currentText.length),
              );
            }
            return;
          }

          double finalValue = value;
          String displayValue = text;

          if (finalValue > 1000000.0) {
            finalValue = 1000000.0;
            displayValue = '1000000';
            controller.value = TextEditingValue(
              text: displayValue,
              selection: TextSelection.collapsed(offset: displayValue.length),
            );
          }

          if (normalizedValue.contains('.')) {
            final parts = normalizedValue.split('.');
            if (parts.length > 1 && parts[1].length > 2) {
              finalValue = (finalValue * 100).round() / 100;
              displayValue = finalValue.toStringAsFixed(2);
              if (text.contains(',')) {
                displayValue = displayValue.replaceAll('.', ',');
              }
              controller.value = TextEditingValue(
                text: displayValue,
                selection: TextSelection.collapsed(offset: displayValue.length),
              );
            }
          }

          // НОВОЕ: сохраняем сумму в исходной валюте (без конвертации в RUB)
          onChanged(finalValue);

          // НОВОЕ: фиксируем текущий курс для этой валюты
          final currentRate = widget.convertAmount(
            1.0,
            currentCurrencyCode,
            'RUB',
          );
          onRateChanged(currentRate);
        } catch (e) {
          // Игнорируем ошибки ввода
        }
      },
    );
  }

  // Создаёт поле для ввода минут
  Widget _buildMinutesTextField({
    required BuildContext context,
    required TextEditingController controller,
    required void Function(int?) onChanged,
    FocusNode? focusNode,
  }) {
    return TextField(
      controller: controller,
      focusNode: focusNode,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: InputDecoration(
        hintText:
            AppLocalizations.of(context)?.notificationMinutes ??
            'notificationMinutes',
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        contentPadding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
      ),
      style: TextStyle(fontSize: _getAdaptiveFontSize(context, 10)),
      onChanged: (text) {
        // Если поле пустое — сразу сообщаем null, ничего не сбрасываем
        if (text.isEmpty) {
          onChanged(null);
          return;
        }

        final value = int.tryParse(text);
        if (value == null) {
          // Не делаем controller.clear()! Это ломает курсор.
          // Просто сообщаем null: пользователь может допечатать или стереть всё сам.
          onChanged(null);
          return;
        }

        final clampedValue = value.clamp(0, 120);

        // Принудительно перезаписываем контроллер ТОЛЬКО если значение выходит за диапазон.
        // Тогда логично поставить «120» и переместить курсор в конец.
        if (clampedValue.toString() != text) {
          final newText = clampedValue.toString();
          controller.value = TextEditingValue(
            text: newText,
            selection: TextSelection.collapsed(offset: newText.length),
          );
        }

        onChanged(clampedValue);
      },
    );
  }

  // Создаёт поле для ввода числового значения
  Widget _buildNumericTextField(
    BuildContext context,
    TextEditingController controller,
    double? currentValue,
    String hintText,
    Function(double) onChanged,
    String? labelText,
  ) {
    final double adaptiveSize = _getAdaptiveFontSize(context, 10);

    return TextField(
      controller: controller,
      keyboardType: TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
      decoration: InputDecoration(
        labelText: labelText,
        hintText: hintText,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        contentPadding: EdgeInsets.symmetric(vertical: 8, horizontal: 12),
        labelStyle: TextStyle(
          fontSize: adaptiveSize,
          fontWeight: FontWeight.w500,
          // ignore: deprecated_member_use
          color: Theme.of(context).colorScheme.onSurface.withOpacity(0.87),
        ),
      ),
      style: TextStyle(
        fontSize: adaptiveSize,
        fontWeight: FontWeight.normal,
        color: Theme.of(context).colorScheme.onSurface,
      ),
      onChanged: (rawText) {
        final String normalized = _normalizeDecimalInput(rawText);

        if (normalized.isEmpty) {
          // Если нужно, можно вызвать onChanged(0.0), но не делай clear()
          return;
        }

        final double? parsedValue = double.tryParse(normalized);
        if (parsedValue == null) {
          // Не делай controller.clear(): это ломает курсор на телефоне.
          return;
        }

        // Ограничение: максимум 10
        if (parsedValue > 10.0) {
          final clamped = 10.0;
          final String normalizedValue = _normalizeDecimalInput(
            clamped.toString(),
          );

          controller.value = controller.value.copyWith(
            text: normalizedValue,
            selection: TextSelection.fromPosition(
              TextPosition(offset: normalizedValue.length),
            ),
          );

          onChanged(clamped);
          return;
        }

        // Перезаписываем controller.value только если нормализованная строка отличается от введённой.
        if (normalized != rawText) {
          controller.value = controller.value.copyWith(
            text: normalized,
            selection: TextSelection.fromPosition(
              TextPosition(offset: normalized.length),
            ),
          );
        }

        onChanged(parsedValue);
      },
    );
  }

  void _onTotalDaysTap() {
    if (_isLoadingSchedule) return; // <-- ЗАЩИТА

    setState(() {
      _isCyclicMode = !_isCyclicMode;

      if (_isCyclicMode) {
        _cycleLength = _schedule.totalDays;
        _saveSchedule();
      } else {
        _cycleLength = 0;
      }
    });
  }

  Future<void> _saveSchedule() async {
    try {
      await _storage.saveSchedule(_schedule.toJson());

      // Сообщаем слушателям (GreetingWidget и другим), что график изменился
      scheduleVersionNotifier.value++;

      if (!mounted) return;
      setState(() {
        _isCyclicMode = true;
        _cycleLength = _schedule.totalDays;
        _areActionsVisible = false;
      });
    } catch (e) {
      rethrow;
    }
  }

  void _shiftStartDateBackward() {
    setState(() {
      if (_schedule.startDate != null) {
        _schedule.startDate = _schedule.startDate!.subtract(
          const Duration(days: 1),
        );
        _updateNextAvailableDate();
      }
    });
  }

  void _shiftStartDateForward() {
    setState(() {
      if (_schedule.startDate != null) {
        _schedule.startDate = _schedule.startDate!.add(const Duration(days: 1));
        _updateNextAvailableDate();
      }
    });
  }

  void _updateNextAvailableDate() {
    if (_schedule.startDate != null && _schedule.totalDays > 0) {
      _nextAvailableDate = _schedule.startDate!.add(
        Duration(days: _schedule.totalDays),
      );
    } else {
      _nextAvailableDate = null;
    }
  }

  double _extractHoursFromString(String timeString) {
    // Убираем всё, кроме цифр и двоеточия
    final cleaned = timeString.replaceAll(RegExp(r'[^\d:]'), '');

    // Разделяем на часы и минуты
    final parts = cleaned.split(':');
    if (parts.length != 2) return 0.0;

    final hours = int.tryParse(parts[0]) ?? 0;
    final minutes = int.tryParse(parts[1]) ?? 0;

    return hours + minutes / 60.0;
  }

  Widget _buildClickableFormulaWithArrows(BuildContext context) {
    // Если включён циклический режим — показываем только формулу без стрелок
    if (_isCyclicMode) {
      return _buildClickableFormula(context);
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Стрелка влево (сдвиг на день назад)
        IconButton(
          icon: const Icon(Icons.arrow_back, size: 20),
          onPressed: _shiftStartDateBackward,
          tooltip:
              AppLocalizations.of(context)?.shiftStartDateBackward ??
              'Shift start date backward',
        ),
        // Основная формула графика
        Expanded(child: _buildClickableFormula(context)),
        // Стрелка вправо (сдвиг на день вперёд)
        IconButton(
          icon: const Icon(Icons.arrow_forward, size: 20),
          onPressed: _shiftStartDateForward,
          tooltip:
              AppLocalizations.of(context)?.shiftGraphStartOneDayForward ??
              'Shift graph start one day forward',
        ),
      ],
    );
  }

  Color _getTextColorForTheme(BuildContext context) {
    switch (widget.themeMode) {
      case ThemeMode.dark:
        return Colors.white;
      case ThemeMode.light:
        return Colors.black;
      case ThemeMode.system:
        // Используем текущую тему из ThemeData
        final brightness = Theme.of(context).brightness;
        return brightness == Brightness.dark ? Colors.white : Colors.black;
      default:
        // Резервный вариант: определяем по яркости фона
        final backgroundColor = Theme.of(context).scaffoldBackgroundColor;
        final luminance = backgroundColor.computeLuminance();
        return luminance > 0.5 ? Colors.black : Colors.white;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingSchedule) {
      return const Center(child: CircularProgressIndicator());
    }

    final days = _getDaysForMonth(_currentMonth);
    final emptyCellsBefore = _getEmptyCellsBeforeFirst(_currentMonth);

    return Center(
      child: SizedBox(
        width: kCalendarWidth,
        child: GestureDetector(
          onHorizontalDragUpdate: _handleDragUpdate,
          onHorizontalDragEnd: _handleDragEnd,
          child: CustomScrollView(
            slivers: [
              _buildHeaderSliver(context),
              _buildWeekdaysHeader(context),
              _buildCalendarGrid(context, days, emptyCellsBefore),

              // 👇 Условие теперь проверяет и дату, и флаг видимости
              if (_schedule.startDate != null && _areActionsVisible)
                SliverToBoxAdapter(
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 8.0),
                    color: Theme.of(context).scaffoldBackgroundColor,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        // Настройки
                        _buildActionIcon(
                          icon: Icons.settings,
                          isFlexible: true,
                          onPressed: () {
                            if (_schedule.shifts.isEmpty) return;

                            final targetDate = _schedule.startDate!.add(
                              Duration(days: _schedule.totalDays - 1),
                            );

                            final shift = _getShiftForDate(targetDate);
                            if (shift != null && shift.type != 0) {
                              _showSettingsDialog(targetDate, shift);
                            }
                          },
                        ),

                        // Вперёд
                        _buildActionIcon(
                          icon: Icons.arrow_forward,
                          isFlexible: true,
                          onPressed: () {
                            final targetDay =
                                _nextAvailableDate ?? DateTime.now();
                            _selectDate(targetDay);
                          },
                        ),

                        // Сменить тип
                        _buildActionIcon(
                          icon: Icons.shuffle,
                          isFlexible: true,
                          onPressed: () {
                            final day = _nextAvailableDate ?? DateTime.now();
                            _changeShiftType(day);
                            final targetDay =
                                _nextAvailableDate ?? DateTime.now();
                            _selectDate(targetDay);
                          },
                        ),

                        // Выходной
                        _buildActionIcon(
                          icon: Icons.hotel,
                          isFlexible: true,
                          onPressed: () {
                            final day = _nextAvailableDate ?? DateTime.now();
                            _changeShiftType(day);
                            _changeShiftType(day);
                          },
                        ),

                        // Отмена
                        _buildActionIcon(
                          icon: Icons.undo,
                          isFlexible: true,
                          onPressed: () {
                            if (_schedule.shifts.isEmpty) return;
                            // Вызываем ТОЧНО тот же метод, что и при клике по части смены
                            _handlePartCancel(-1);
                          },
                        ),

                        // Готово (скрывает панель)
                        _buildActionIcon(
                          icon: Icons.check,
                          isFlexible: true,
                          onPressed: () {
                            if (_schedule.totalDays == 0) return;
                            setState(() {
                              _isCyclicMode = true;
                              _cycleLength = _schedule.totalDays;
                              _areActionsVisible = false;
                              _saveSchedule();
                            });
                            _jumpToStartDate();
                          },
                        ),
                      ],
                    ),
                  ),
                ),

              _buildFooter(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionIcon({
    required IconData icon,
    required VoidCallback onPressed,
    bool isPrimary = false,
    bool isFlexible = false,
  }) {
    final theme = Theme.of(context);

    // Адаптивный размер иконки: 24 как база на ширине 380,
    // от 18 до 30 — чтобы на узких экранах не мельчало, на больших не раздувалось
    final iconSize = _getAdaptiveIconSize(context, 24);
    // Паддинг тоже масштабируем: он определяет зону тапа
    final padding = (iconSize * 0.5).clamp(8.0, 14.0);

    final bgColor = isPrimary
        ? theme.colorScheme.primary
        : theme.colorScheme.surfaceContainerHighest;
    final fgColor = isPrimary
        ? theme.colorScheme.onPrimary
        : theme.colorScheme.onSurfaceVariant;

    final button = Material(
      type: MaterialType.circle,
      color: bgColor.withValues(alpha: 0.12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        child: Padding(
          padding: EdgeInsets.all(padding),
          child: Icon(icon, color: fgColor, size: iconSize),
        ),
      ),
    );

    // Гибкая кнопка забирает свою долю ширины ряда — overflow невозможен
    return isFlexible ? Expanded(child: Center(child: button)) : button;
  }

  double _getAdaptiveIconSize(BuildContext context, double baseSize) {
    final screenWidth = MediaQuery.of(context).size.width;
    const baseWidth = 380.0;
    final ratio = screenWidth / baseWidth;
    return (baseSize * ratio).clamp(18.0, 30.0);
  }

  // Для внешнего вызова (например, из кнопки «Редактировать» в футере)
  void _resetActions() {
    setState(() {
      _areActionsVisible = true;
      _isCyclicMode = false;
      _cycleLength = 0;
    });
  }

  double _dragOffset = 0.0;

  void _handleDragUpdate(DragUpdateDetails details) {
    setState(() {
      _dragOffset += details.delta.dx;
    });
  }

  void _handleDragEnd(DragEndDetails details) {
    const double threshold = 100.0; // Минимальная дистанция свайпа

    if (_dragOffset.abs() > threshold) {
      if (_dragOffset > 0) {
        _changeMonth(-1); // Свайп вправо — предыдущий месяц
      } else {
        _changeMonth(1); // Свайп влево — следующий месяц
      }
    }

    // Сброс смещения после обработки
    setState(() {
      _dragOffset = 0.0;
    });
  }

  Widget _buildHeaderSliver(BuildContext context) {
    return SliverToBoxAdapter(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              icon: const Icon(Icons.chevron_left),
              onPressed: () => _changeMonth(-1),
            ),
            Expanded(
              child: GestureDetector(
                onTap: () => _showMonthPickerDialog(context),
                child: Center(
                  child: Text(
                    CalendarLocalizations.formatDate(_currentMonth, context),
                    style: _getHeaderTextStyle(context).copyWith(
                      color: Colors.blue, // <-- название месяца теперь синее
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),

            IconButton(
              icon: const Icon(Icons.chevron_right),
              onPressed: () => _changeMonth(1),
            ),
          ],
        ),
      ),
    );
  }

  void _showMonthPickerDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) {
        final screenWidth = MediaQuery.of(context).size.width;
        final maxWidth = 380.0;
        final targetWidth = screenWidth * 0.98; // 90 % ширины экрана

        final finalWidth = targetWidth < maxWidth ? targetWidth : maxWidth;

        // Высота = ширина × коэффициент (сохраняем пропорции)
        final height = finalWidth * (720 / 380); // Коэффициент 720/380 = 2

        return Dialog(
          insetPadding: EdgeInsets.all(4),
          child: Container(
            width: finalWidth,
            height: height,
            constraints: BoxConstraints(
              maxWidth: 380,
              maxHeight: 720, // Максимум 720 даже на больших экранах
            ),
            padding: EdgeInsets.only(left: 4, right: 4, top: 8, bottom: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildYearNavigationInDialog(context),
                SizedBox(height: 8),
                Expanded(child: _buildMonthPickerGrid(context)),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildYearNavigationInDialog(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _buildYearArrowButton(
            context: context,
            icon: Icons.chevron_left,
            onTap: () => _changeYearInDialog(-1),
          ),
          const SizedBox(width: 16),
          InkWell(
            onTap: _handleYearClick,
            child: Text(
              _currentMonth.year.toString(),
              style: _getDialogTitleStyle(context).copyWith(
                color: Colors.blue, // <-- год теперь синий
              ),
            ),
          ),
          const SizedBox(width: 16),
          _buildYearArrowButton(
            context: context,
            icon: Icons.chevron_right,
            onTap: () => _changeYearInDialog(1),
          ),
        ],
      ),
    );
  }

  void _handleYearClick() async {
    final hasAccess = await PremiumService.checkAndRequestAccess(context);
    if (!hasAccess) {
      return;
    }

    showDialog(
      // ignore: use_build_context_synchronously
      context: context,
      builder: (context) => Dialog(
        insetPadding: const EdgeInsets.all(4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Container(
          width: MediaQuery.of(context).size.width * 0.9, // ~90% ширины экрана
          height: MediaQuery.of(context).size.height * 0.8, // 80% высоты экрана
          padding: const EdgeInsets.all(4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Заголовок с текущим годом
              Padding(
                padding: const EdgeInsets.only(top: 16, bottom: 8),
                child: Text(
                  _currentMonth.year.toString(),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              // Таблица с данными по месяцам
              Expanded(
                child: YearSummaryTable(
                  year: _currentMonth.year,
                  exchangeRateToRub: _schedule.globalExchangeRateToRub,
                  selectedCurrencyCode: widget.selectedCurrencyCode,
                  convertFromItem: widget.convertFromItem,
                ),
              ),
              // Кнопка «Назад»
              ElevatedButton(
                onPressed: () {
                  Navigator.of(context).pop();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 32,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.arrow_back, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      AppLocalizations.of(context)!.back,
                      style: const TextStyle(fontSize: 16),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildYearArrowButton({
    required BuildContext context,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    final colorScheme = Theme.of(context).colorScheme;

    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.transparent, // Полностью прозрачный фон
        ),
        child: Icon(
          icon,
          color: colorScheme.onSurface, // Цвет иконки автоматически контрастный
          size: 20, // Можно регулировать размер
        ),
      ),
    );
  }

  void _changeYearInDialog(int deltaYears) {
    setState(() {
      _currentMonth = DateTime(
        _currentMonth.year + deltaYears,
        _currentMonth.month,
      );
    });
    // Закрываем и заново открываем диалог, чтобы обновить содержимое
    Navigator.of(context).pop();
    _showMonthPickerDialog(context);
  }

  Widget _buildMonthPickerGrid(BuildContext context) {
    return MonthPickerGrid(
      currentMonth: _currentMonth,
      onMonthSelected: (selectedMonth) {
        setState(() {
          _currentMonth = selectedMonth;
        });
        Navigator.of(context).pop();
      },
      theme: Theme.of(context),

      // ✅ ДОБАВИТЬ: конвертация, как в _formatDisplayText
      exchangeRateToRub: _schedule.globalExchangeRateToRub,
      selectedCurrencyCode: widget.selectedCurrencyCode,
      convertFromItem: widget.convertFromItem,
    );
  }

  Widget _buildWeekdaysHeader(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (l10n == null) return const SizedBox.shrink();

    final localizedWeekdays = CalendarLocalizations.getWeekdays(context);

    // Берём эталонное название понедельника из локализации (например, "Понедельник")
    final mondayLabel = l10n.monday;

    // Ищем индекс, нормализуя регистр у обоих значений
    final mondayIndex = localizedWeekdays.indexWhere(
      (day) => day.toLowerCase() == mondayLabel.toLowerCase(),
    );

    // Если вдруг не нашли — просто возвращаем список как есть (чтобы UI не ломался)
    final weekdays = mondayIndex == -1
        ? localizedWeekdays
        : List<String>.generate(7, (i) {
            final idx = (mondayIndex + i) % 7;
            return localizedWeekdays[idx];
          });

    return SliverToBoxAdapter(
      child: Container(
        width: kCalendarWidth,
        padding: EdgeInsets.symmetric(
          horizontal: kCellPadding.horizontal,
          vertical: 8,
        ),
        color: Theme.of(context).scaffoldBackgroundColor,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(weekdays.length, (i) {
            // В порядке Пн–Вт–Ср–Чт–Пт–Сб–Вс выходные — это индексы 5 и 6
            final isWeekend = i == 5 || i == 6;
            final textColor = isWeekend
                ? kWeekendTextColor
                : _getTextColorForTheme(context);

            return Expanded(
              child: Container(
                alignment: Alignment.center,
                child: Text(
                  weekdays[i],
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: _getAdaptiveFontSize(context, 14),
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }

  Widget _buildCalendarGrid(
    BuildContext context,
    List<DateTime> days,
    int emptyCellsBefore,
  ) {
    return SliverGrid.builder(
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 7,
        childAspectRatio: 1.0, // квадратное соотношение сторон
        mainAxisSpacing: kCellPadding.vertical, // отступы между рядами
        crossAxisSpacing: kCellPadding.horizontal, // отступы между колонками
      ),
      itemCount: days.length + emptyCellsBefore,
      itemBuilder: (context, index) {
        if (index < emptyCellsBefore) {
          return _buildEmptyCell();
        } else {
          final day = days[index - emptyCellsBefore];
          return _buildDayCell(context, day);
        }
      },
    );
  }

  Widget _buildEmptyCell() {
    return Container(
      margin: kCellPadding,
      decoration: BoxDecoration(
        color: kEmptyCellColor,
        borderRadius: BorderRadius.circular(kCellBorderRadius),
      ),
    );
  }

  Widget _buildDayCell(BuildContext context, DateTime day) {
    final actualTime = _getActualTimeForDate(day);

    Color cellColor = Theme.of(context).scaffoldBackgroundColor;
    TextStyle textStyle = _getDayTextStyle(context);
    BoxDecoration? decoration;

    // 1. Получаем данные
    Shift? associatedShift;
    if (_schedule.startDate != null) {
      associatedShift = _getShiftForDate(day);
    }

    // 2. ГЛАВНАЯ ЛОГИКА: определяем, есть ли РЕАЛЬНОЕ отличие во времени
    // Это единственный критерий для серого цвета. Тип дня (выходной/смена) не важен.
    bool hasTimeDeviation = false;

    if (associatedShift != null && actualTime != null) {
      hasTimeDeviation =
          !_timesEqual(actualTime.shiftStart, associatedShift.startTime) ||
          !_timesEqual(actualTime.shiftEnd, associatedShift.endTime) ||
          !_timesEqual(actualTime.breakStart, associatedShift.breakStart) ||
          !_timesEqual(actualTime.breakEnd, associatedShift.breakEnd);
    }

    // 3. Выбираем базовый цвет ячейки
    if (hasTimeDeviation) {
      // Если времена отличаются — всегда серый (смешанный с цветом смены для эстетики)
      cellColor =
          Color.lerp(
            associatedShift?.color ?? Colors.grey,
            Colors.grey,
            0.6, // степень прозрачности/смешивания
          ) ??
          Colors.grey;
    } else {
      // Если отличий нет — красим по обычной логике
      if (associatedShift == null) {
        // График не настроен (startDate == null)
        cellColor = Theme.of(context).scaffoldBackgroundColor;
      } else if (associatedShift.type == 0) {
        // Выходной без изменений: прозрачный (в циклическом режиме) или лёгкий серый
        cellColor = _isCyclicMode
            ? Colors.transparent
            : Colors.grey.withValues(alpha: 0.1);
      } else {
        // Рабочая смена без изменений: цвет смены
        cellColor = associatedShift.color;
      }
    }

    // 4. Определяем стиль текста (эта часть осталась без изменений, она корректна)
    Color textColor;

    if (_isHoliday(day)) {
      textColor = kHolidayTextColor;
      textStyle = TextStyle(
        fontSize: _getAdaptiveFontSize(context, 16),
        color: textColor,
        fontWeight: FontWeight.bold,
      );
    } else if (_isWeekend(day)) {
      textColor = kWeekendTextColor;
    } else if (associatedShift != null && associatedShift.type == 0) {
      final brightness = Theme.of(context).brightness;
      textColor = brightness == Brightness.dark ? Colors.white : Colors.black;
    } else {
      final luminance = cellColor.computeLuminance();
      if (luminance > 0.8) {
        textColor = Colors.black;
      } else if (luminance < 0.2) {
        textColor = Colors.white;
      } else {
        textColor = luminance > 0.5 ? Colors.black : Colors.white;
      }
    }

    textStyle = TextStyle(
      fontSize: _getAdaptiveFontSize(context, 16),
      color: textColor,
      fontWeight: textStyle.fontWeight ?? FontWeight.normal,
    );

    bool isToday = _isSameDay(day, DateTime.now());
    bool isNextAvailable =
        !_isCyclicMode &&
        _nextAvailableDate != null &&
        _isSameDay(day, _nextAvailableDate!);

    // 5. Логика рамок (сохранена твоя оригинальная логика)
    if (isToday && isNextAvailable) {
      Color nextShiftColor;
      if (_pendingShiftType != null) {
        nextShiftColor = _getShiftColor(_pendingShiftType!);
      } else {
        nextShiftColor = _schedule.shifts.isEmpty
            ? Colors.grey
            : _schedule.shifts.last.color;
      }

      decoration = BoxDecoration(
        border: Border.all(color: kTodayColor, width: 2),
        borderRadius: BorderRadius.circular(kCellBorderRadius),
        color: cellColor,
      );

      return _buildGestureDetector(
        context: context,
        day: day,
        decoration: decoration,
        textStyle: textStyle,
        child: Container(
          decoration: BoxDecoration(
            border: Border.all(color: nextShiftColor, width: 2),
            borderRadius: BorderRadius.circular(kCellBorderRadius - 1),
          ),
          child: Center(child: Text(day.day.toString(), style: textStyle)),
        ),
      );
    } else if (isToday) {
      decoration = BoxDecoration(
        border: Border.all(color: kTodayColor, width: 2),
        borderRadius: BorderRadius.circular(kCellBorderRadius),
        color: cellColor,
      );
    } else if (associatedShift != null) {
      decoration = BoxDecoration(
        color: cellColor,
        borderRadius: BorderRadius.circular(kCellBorderRadius),
      );
    } else if (isNextAvailable && _pendingShiftType != 0) {
      Color nextShiftColor;
      if (_pendingShiftType != null) {
        nextShiftColor = _getShiftColor(_pendingShiftType!);
      } else {
        nextShiftColor = _schedule.shifts.isEmpty
            ? Colors.grey
            : _schedule.shifts.last.color;
      }

      decoration = BoxDecoration(
        border: Border.all(color: nextShiftColor, width: 2),
        borderRadius: BorderRadius.circular(kCellBorderRadius),
      );
    } else if (_pendingShiftType == 0 && isNextAvailable) {
      Color borderColor = Colors.grey;
      cellColor = _isCyclicMode
          ? Theme.of(context).scaffoldBackgroundColor
          : Colors.grey.withValues(alpha: 0.1);

      decoration = BoxDecoration(
        color: cellColor,
        border: Border.all(color: borderColor, width: 2),
        borderRadius: BorderRadius.circular(kCellBorderRadius),
      );
    } else {
      decoration = BoxDecoration(
        color: cellColor,
        borderRadius: BorderRadius.circular(kCellBorderRadius),
      );
    }

    return _buildGestureDetector(
      context: context,
      day: day,
      decoration: decoration,
      textStyle: textStyle,
      child: Container(
        margin: kCellPadding,
        decoration: decoration,
        child: Center(child: Text(day.day.toString(), style: textStyle)),
      ),
    );
  }

  Widget _buildGestureDetector({
    required BuildContext context,
    required DateTime day,
    required BoxDecoration decoration,
    required TextStyle textStyle,
    required Widget child,
  }) {
    return GestureDetector(
      onTap: () {
        if (_isCyclicMode) {
          _showDayCard(day);
          return;
        }

        // При первом клике — просто запускаем обычную логику старта
        if (_schedule.startDate == null) {
          _selectDate(day);
          // Панель больше не показываем — вместо неё иконки под календарём
          return;
        }

        // Обычная логика для остальных случаев
        final shift = _getShiftForDate(day);
        if (shift != null) {
          if (shift.type != 0) {
            _showSettingsDialog(day, shift);
          } else {
            _showError(
              AppLocalizations.of(context)!.weekendSettingsUnavailable,
            );
          }
        } else if (_nextAvailableDate != null &&
            _isSameDay(day, _nextAvailableDate!)) {
          _selectDate(day);
        }
      },
      onDoubleTap: () {
        if (!_isCyclicMode) {
          _changeShiftType(day);
        }
      },
      onLongPress: () {
        if (!_isCyclicMode) {
          _changeShiftType(day);
        }
      },
      child: child,
    );
  }

  // Выносим карту на уровень класса (в _CustomCalendarState)
  final Map<String, String Function(AppLocalizations)> _holidayKeys = {
    '01-01': (l) => l.holidayNewYear,
    '01-02': (l) => l.holidayNewYearHolidays,
    '01-03': (l) => l.holidayNewYearHolidays,
    '01-04': (l) => l.holidayNewYearHolidays,
    '01-05': (l) => l.holidayNewYearHolidays,
    '01-06': (l) => l.holidayNewYearHolidays,
    '01-07': (l) => l.holidayChristmas,
    '01-08': (l) => l.holidayNewYearHolidays,
    '02-23': (l) => l.holidayDefenderDay,
    '03-08': (l) => l.holidayWomensDay,
    '05-01': (l) => l.holidaySpringLabor,
    '05-09': (l) => l.holidayVictoryDay,
    '06-12': (l) => l.holidayRussiaDay,
    '11-04': (l) => l.holidayUnityDay,
  };

  String _getHolidayDisplayName(DateTime holidayDate) {
    final l10n = AppLocalizations.of(context)!;
    final key =
        '${holidayDate.month.toString().padLeft(2, '0')}-${holidayDate.day.toString().padLeft(2, '0')}';
    return _holidayKeys[key]?.call(l10n) ?? l10n.holidayGeneric;
  }

  String? _getHolidayName(DateTime day) {
    // Ручной поиск праздника в списке
    for (final holiday in kHolidays) {
      if (holiday.month == day.month && holiday.day == day.day) {
        return _getHolidayDisplayName(holiday);
      }
    }
    // Если праздник не найден, возвращаем null
    return null;
  }

  bool _timesEqual(TimeOfDay? a, TimeOfDay? b) {
    // 1. Если оба null — считаем равными
    if (a == null && b == null) return true;

    // 2. Если один null, а другой нет — смотрим, не является ли «не null» просто 00:00
    final TimeOfDay zeroTime = const TimeOfDay(hour: 0, minute: 0);

    if (a == null) {
      return b == zeroTime; // null считаем равным 00:00
    }
    if (b == null) {
      return a == zeroTime;
    }

    // 3. Оба не null — сравниваем часы и минуты
    return a.hour == b.hour && a.minute == b.minute;
  }

  void _showDayCard(DateTime date) {
    final isWeekend = _isWeekend(date);
    final isHoliday = _isHoliday(date);
    final holidayName = _getHolidayName(date);

    final Shift? shift = _getShiftForDate(date);
    final ActualDayTime? actualTime = _getActualTimeForDate(date);

    showDialog(
      context: context,
      builder: (context) => Material(
        type: MaterialType.transparency,
        child: DayCard(
          date: date,
          isWeekend: isWeekend,
          isHoliday: isHoliday,
          holidayName: holidayName,
          shift: shift,
          shiftStartTime: shift?.startTime,
          shiftEndTime: shift?.endTime,
          breakStartTime: shift?.breakStart,
          breakEndTime: shift?.breakEnd,
          actualShiftStartTime: actualTime?.shiftStart,
          actualShiftEndTime: actualTime?.shiftEnd,
          actualBreakStartTime: actualTime?.breakStart,
          actualBreakEndTime: actualTime?.breakEnd,

          onTimeValuesChanged:
              (
                TimeOfDay? userStart,
                TimeOfDay? userEnd,
                TimeOfDay? userBreakStart,
                TimeOfDay? userBreakEnd,
              ) {
                if (userStart == null &&
                    userEnd == null &&
                    userBreakStart == null &&
                    userBreakEnd == null) {
                  _updateActualTimeForDate(date, null);
                  return;
                }

                final newActual = ActualDayTime(
                  isModifiedWeekend: isWeekend && shift?.type == 0,
                  hasTimeAdjustment: true,
                  shiftStart: userStart,
                  shiftEnd: userEnd,
                  breakStart: userBreakStart,
                  breakEnd: userBreakEnd,
                );
                _updateActualTimeForDate(date, newActual);
              },

          isModifiedWeekend: actualTime?.isModifiedWeekend ?? false,
          works: _monthWorks
              .where((w) => DateUtils.isSameDay(w.date, date))
              .toList(),
          onWorkItemsChanged: (updatedWorks) {
            // ... твой существующий код
          },
          schedule: _schedule,

          // ✅ ДОБАВИТЬ: проброс валюты отображения и конвертации
          selectedCurrencyCode: widget.selectedCurrencyCode,
          convertFromItem: widget.convertFromItem,
        ),
      ),
    );
  }

  Widget _buildFooter(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    final hasSchedule = _schedule.totalDays > 0;
    final displayText = hasSchedule
        ? '' // Пустая строка — не будет отображаться, но тип String
        : localizations?.createSchedule ?? 'createSchedule';

    return SliverToBoxAdapter(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
        color: Theme.of(context).scaffoldBackgroundColor,
        child: SizedBox(
          width: kCalendarWidth,
          child: hasSchedule
              ? _buildClickableFormulaWithArrows(context)
              : Text(
                  displayText,
                  style: TextStyle(
                    fontSize: _getAdaptiveFontSize(context, 16.0),
                    color:
                        Theme.of(context).textTheme.bodyLarge?.color ??
                        Colors.black,
                    fontWeight: FontWeight.normal,
                  ),
                  textAlign: TextAlign.center,
                ),
        ),
      ),
    );
  }

  String _formatDisplayText(
    String rightPart,
    String nightHours,
    String formattedMoney,
    DateTime date,
    NumberFormat currencyFormat, // ✅ формат с локалью контекста
  ) {
    final double moneyInRUB = double.tryParse(formattedMoney) ?? 0.0;

    final double convertedAmount = widget.convertFromItem(
      moneyInRUB,
      _schedule.globalExchangeRateToRub,
      widget.selectedCurrencyCode,
      date,
    );

    final String currencySymbol = _getCurrencySymbol(
      widget.selectedCurrencyCode,
    );

    // Локальный разделитель: 1234,56 в ru, 1,234.56 в en
    final String formattedConverted = currencyFormat.format(convertedAmount);

    return '$rightPart$nightHours = $formattedConverted $currencySymbol';
  }

  String _getCurrencySymbol(String currencyCode) {
    return kCurrencies.firstWhere(
      ((c) => c['code'] == currencyCode),
      orElse: () => {'symbol': '₽'},
    )['symbol']!;
  }

  Widget _buildClickableFormula(BuildContext context) {
    AppLocalizations.of(context);

    if (!_isCyclicMode) {
      // Режим редактирования: показываем формулу смен (тут ничего не меняем)
      final parts = <Widget>[];

      for (int i = 0; i < _schedule.shifts.length; i++) {
        final shift = _schedule.shifts[i];
        String partText;

        if (shift.type == 0) {
          partText = '${shift.count}${AppLocalizations.of(context)!.offDays}';
        } else {
          partText =
              '${shift.count}.${shift.type}${AppLocalizations.of(context)!.shifts}';
        }

        Widget partWidget;

        if (i == _schedule.shifts.length - 1) {
          partWidget = GestureDetector(
            onTap: () => _onPartTap(i),
            child: Text(
              partText,
              style: TextStyle(
                fontSize: _getAdaptiveFontSize(context, 12.0),
                color: Colors.blue,
                fontWeight: FontWeight.bold,
              ),
            ),
          );
        } else {
          partWidget = Text(
            partText,
            style: TextStyle(
              fontSize: _getAdaptiveFontSize(context, 12.0),
              color: _getTextColorForTheme(context),
            ),
          );
        }

        parts.add(partWidget);

        if (i < _schedule.shifts.length - 1) {
          parts.add(
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Text(
                '+',
                style: TextStyle(fontSize: _getAdaptiveFontSize(context, 12.0)),
              ),
            ),
          );
        }
      }

      final hasWorkHours = _schedule.getTotalWorkMinutes() > 0;
      final workHoursDisplay = hasWorkHours
          ? ' (${_schedule.formatTotalWorkHours()})'
          : '';

      parts.add(
        Text(
          '=',
          style: TextStyle(
            fontSize: _getAdaptiveFontSize(context, 12.0),
            fontWeight: FontWeight.normal,
            color: _getTextColorForTheme(context),
          ),
        ),
      );

      parts.add(
        GestureDetector(
          onTap: _onTotalDaysTap,
          child: Text(
            '${_schedule.totalDays}${AppLocalizations.of(context)!.days}$workHoursDisplay',
            style: TextStyle(
              fontSize: _getAdaptiveFontSize(context, 12.0),
              fontWeight: FontWeight.bold,
              color: Colors.blue,
            ),
          ),
        ),
      );

      return Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(color: Colors.transparent),
        child: Center(
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: 2,
            runSpacing: 6,
            children: parts,
          ),
        ),
      );
    } else {
      // Циклический режим: расчёт суммы с ГЛОБАЛЬНЫМИ тарифом и коэффициентом
      final detailedHours = _schedule.getTotalWorkHoursForMonthFormatted(
        _currentMonth,
      );
      final nightHours = _schedule.getNightHoursForMonthFormatted(
        _currentMonth,
      );

      final partsSplit = detailedHours.split('=');
      final leftPart = partsSplit[0];
      final rightPart = partsSplit.length > 1 ? partsSplit[1] : '';

      final totalHours = _extractHoursFromString(rightPart);
      final nightHoursValue = _extractHoursFromString(nightHours);

      // Глобальные тариф и коэффициент
      final double hourlyRate = (_schedule.globalHourlyRate ?? 0.0).toDouble();
      final double nightMultiplier = (_schedule.globalNightMultiplier ?? 1.5)
          .toDouble();

      // Сумма: базовая оплата + доплата за ночные
      final double basePay = totalHours * hourlyRate;
      final double nightBonus =
          nightHoursValue * (nightMultiplier - 1) * hourlyRate;
      final double totalMoney = basePay + nightBonus;

      // Без потери копеек до конвертации
      final formattedMoney = totalMoney.toStringAsFixed(2);

      // Локализованный формат: 1234,56 в ru, 1,234.56 в en
      final currencyFormat = NumberFormat(
        '#,##0.00',
        Localizations.localeOf(context).toString(),
      );

      return Container(
        padding: const EdgeInsets.all(8),
        decoration: const BoxDecoration(color: Colors.transparent),
        child: Center(
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 4,
                children: _buildColoredShiftParts(leftPart.split('+')),
              ),
              Text(
                '=',
                style: TextStyle(
                  fontSize: _getAdaptiveFontSize(context, 12.0),
                  fontWeight: FontWeight.normal,
                  color:
                      Theme.of(context).textTheme.bodyLarge?.color ??
                      Colors.black,
                ),
              ),
              GestureDetector(
                onTap: () {
                  // Вместо ручного setState — вызываем наш готовый метод сброса
                  _resetActions();
                  _jumpToStartDate();
                },
                child: Text(
                  _formatDisplayText(
                    rightPart,
                    nightHours,
                    formattedMoney,
                    _lastSavedRateDate, // дата последнего сохранённого курса
                    currencyFormat, // локализованный формат
                  ),
                  style: TextStyle(
                    fontSize: _getAdaptiveFontSize(context, 12.0),
                    fontWeight: FontWeight.bold,
                    color: Colors.blue,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
  }

  void _jumpToStartDate() {
    if (_schedule.startDate != null) {
      setState(() {
        _currentMonth = _schedule.startDate!;
      });
    }
  }

  Shift? _getShiftForDate(DateTime date) {
    if (_schedule.startDate == null) return null;

    // Если включён циклический режим, вычисляем позицию в цикле
    if (_isCyclicMode && _cycleLength > 0) {
      // Количество дней от начала графика до искомой даты
      final daysFromStart = date.difference(_schedule.startDate!).inDays;
      // Позиция в цикле (остаток от деления на длину цикла)
      final cyclePosition = daysFromStart % _cycleLength;

      // Проходим по сменам и находим ту, что соответствует позиции в цикле
      DateTime currentDate = _schedule.startDate!;
      for (final shift in _schedule.shifts) {
        for (int i = 0; i < shift.count; i++) {
          // Если текущая дата соответствует позиции в цикле, возвращаем смену
          if (currentDate.difference(_schedule.startDate!).inDays ==
              cyclePosition) {
            return shift;
          }
          currentDate = currentDate.add(const Duration(days: 1));
        }
      }
      return null; // если не нашли смену для позиции
    } else {
      // Обычный режим: ищем смену по прямой последовательности дней
      DateTime currentDate = _schedule.startDate!;
      for (final shift in _schedule.shifts) {
        for (int i = 0; i < shift.count; i++) {
          if (_isSameDay(date, currentDate)) {
            return shift;
          }
          currentDate = currentDate.add(const Duration(days: 1));
        }
      }
    }
    return null;
  }

  @override
  void dispose() {
    _localMinutesController?.dispose();
    super.dispose();
  }
}

// ignore: unused_element
class _WeekdaysHeaderDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;
  final double height;

  _WeekdaysHeaderDelegate({required this.child, required this.height});

  @override
  double get minExtent => height;
  @override
  double get maxExtent => height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return child;
  }

  @override
  bool shouldRebuild(_WeekdaysHeaderDelegate oldDelegate) =>
      oldDelegate.height != height;
}
