import 'dart:collection';

class RateCacheService {
  // Используем LinkedHashMap для сохранения порядка добавления
  final LinkedHashMap<DateTime, Map<String, double>> _cachedRates =
      LinkedHashMap();

  void saveRates(DateTime date, Map<String, double> rates) {
    _cachedRates[date] = rates;
    // Ограничиваем кэш последними 30 днями
    if (_cachedRates.length > 30) {
      _cachedRates.remove(_cachedRates.keys.first);
    }
  }

  Map<String, double>? getRatesForDate(DateTime date) {
    return _cachedRates[date];
  }

  bool hasRatesForDate(DateTime date) {
    return _cachedRates.containsKey(date);
  }
}
