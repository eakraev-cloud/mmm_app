import 'package:mmm_app/models/month_consolidated_data.dart';
import 'package:mmm_app/day_card.dart'; // или ваш тип данных дня
import '../services/currency_service.dart';

class MonthConsolidationService {
  Future<MonthConsolidatedData> getMonthData(
    int year,
    int month,
    List<DayCard> allDays,
  ) async {
    Duration totalWork = Duration();
    Duration nightWork = Duration();
    int totalWorks = 0;
    double totalRevenue = 0.0;

    final lastDayOfMonth = DateTime(year, month + 1, 0);

    // Получаем курсы валют на последний день месяца
    final currencyService = CurrencyService();
    final rates = await currencyService.fetchRatesForDate(lastDayOfMonth);

    for (final day in allDays) {
      if (day.date.year == year && day.date.month == month) {
        // Расчёт часов для дня
        final dayDuration = _calculateDayDuration(day);
        totalWork += dayDuration['total'] ?? Duration();
        nightWork += dayDuration['night'] ?? Duration();

        // Подсчёт работ и выручки
        for (final work in day.works ?? []) {
          totalWorks++;
          totalRevenue += work.price * work.quantity;
        }
      }
    }

    return MonthConsolidatedData(
      totalWorkHours: totalWork,
      nightHours: nightWork,
      totalWorkItems: totalWorks,
      totalRevenueRUB: totalRevenue,
      currencyRates: rates,
    );
  }

  Map<String, Duration> _calculateDayDuration(DayCard day) {
    // Здесь должна быть логика расчёта длительности смены и ночных часов
    // Можно перенести из DayCard._calculateShiftDuration
    // или использовать общий утилитарный метод
    // ...
    return {'total': Duration(), 'night': Duration()}; // заглушка
  }
}
