import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import '../models/currency_rate.dart';

/// Кэш курсов ЦБ по датам. Единственный источник для конвертации:
/// если интернета нет — конвертация идёт по ближайшему сохранённому курсу.
class CachedRates {
  static const String _prefsKey = 'currency_rates_cache_v2';
  static Map<String, Map<String, double>> _memory = {};
  static bool _loaded = false;

  /// Момент последнего успешного запроса к ЦБ (в памяти сессии).
  static DateTime? lastFetchTime;

  /// Кэш устарел, если данных нет вообще или последний успешный
  /// запрос к ЦБ был больше часа назад.
  static bool get isStale {
    final t = lastFetchTime;
    return t == null || DateTime.now().difference(t) > const Duration(hours: 1);
  }

  static String _dateKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static Future<void> ensureLoaded() async {
    if (_loaded) return;
    _loaded = true;

    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw != null) {
        final decoded = json.decode(raw) as Map<String, dynamic>;
        _memory = decoded.map(
          (k, v) => MapEntry(
            k,
            (v as Map<String, dynamic>).map(
              (c, r) => MapEntry(c, (r as num).toDouble()),
            ),
          ),
        );
      }
    } catch (_) {
      _memory = {};
    }
  }

  static void update(DateTime date, Map<String, double> rates) {
    if ((rates['USD'] ?? 0) <= 0 || (rates['EUR'] ?? 0) <= 0) return;
    _memory[_dateKey(date)] = rates;
    _persist();
  }

  static Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, json.encode(_memory));
    } catch (_) {}
  }

  /// Курсы на дату с реальной датой курса: точная дата, иначе ближайший
  /// предыдущий сохранённый день (по всему кэшу, без ограничения в 7 дней).
  /// null — более ранних данных нет.
  /// Возвращает запись (дата курса, курсы).
  static (DateTime, Map<String, double>)? forDateDetailed(DateTime date) {
    final target = _dateKey(date);
    // формат 'YYYY-MM-DD' сравнивается лексикографически
    String? bestKey;

    for (final key in _memory.keys) {
      if (key.compareTo(target) <= 0) {
        if (bestKey == null || key.compareTo(bestKey) > 0) {
          bestKey = key;
        }
      }
    }

    if (bestKey == null) return null;
    final rates = _memory[bestKey];
    if (rates != null && (rates['USD'] ?? 0) > 0 && (rates['EUR'] ?? 0) > 0) {
      return (DateTime.tryParse(bestKey) ?? date, rates);
    }
    return null;
  }

  /// Только курсы (без даты). null — более ранних данных нет.
  static Map<String, double>? forDate(DateTime date) =>
      forDateDetailed(date)?.$2;

  /// Последний сохранённый день с реальной датой. null — кэш пуст.
  static (DateTime, Map<String, double>)? latestDetailed() {
    final last = getLastSavedRateDate();
    if (last == null) return null;
    return forDateDetailed(last);
  }

  static Map<String, double>? latestRates() => latestDetailed()?.$2;

  static bool hasDataForDate(DateTime date) =>
      _memory.containsKey(_dateKey(date));

  /// Дата последнего сохранённого курса (максимальный ключ кэша).
  /// null — кэш пуст.
  static DateTime? getLastSavedRateDate() {
    if (_memory.isEmpty) return null;
    DateTime? latest;
    for (final key in _memory.keys) {
      final d = DateTime.tryParse(key); // 'YYYY-MM-DD' парсится напрямую
      if (d != null && (latest == null || d.isAfter(latest))) {
        latest = d;
      }
    }
    return latest;
  }
}

class CurrencyService {
  static const String _baseUrl = 'https://www.cbr-xml-daily.ru/archive';

  static String _archiveUrl(DateTime date) {
    final dateStr =
        '${date.year}/${date.month.toString().padLeft(2, '0')}/${date.day.toString().padLeft(2, '0')}';
    return '$_baseUrl/$dateStr/daily_json.js';
  }

  /// Извлекает курсы и РЕАЛЬНУЮ дату курса из ответа ЦБ.
  /// В поле Date — дата, к которой относится курс (формат ISO 8601).
  static (Map<String, double>, DateTime) _parseResponse(
    Map<String, dynamic> data,
    DateTime fallbackDate,
  ) {
    final Map<String, dynamic> valute = data['Valute'];
    final rates = {'RUB': 1.0, 'USD': 0.0, 'EUR': 0.0};

    for (final entry in valute.entries) {
      final currency = CurrencyRate.fromJson(entry.value);
      rates[currency.code] = currency.value / currency.nominal;
    }

    final actualDate =
        DateTime.tryParse(data['Date']?.toString() ?? '') ?? fallbackDate;
    return (rates, actualDate);
  }

  /// Старый интерфейс — обёртка над подробной версией.
  Future<Map<String, double>> fetchRatesForDate(DateTime date) async {
    final info = await fetchRatesWithDate(date);
    return info.rates;
  }

  ({Map<String, double> rates, DateTime rateDate}) _offlineFallback(
    DateTime date,
  ) {
    if (date.isAfter(DateTime.now())) {
      final latest = CachedRates.latestDetailed();
      if (latest != null) return (rates: latest.$2, rateDate: latest.$1);
    } else {
      final detail = CachedRates.forDateDetailed(date);
      if (detail != null) return (rates: detail.$2, rateDate: detail.$1);
    }
    return (rates: {'RUB': 1.0, 'USD': 0.0, 'EUR': 0.0}, rateDate: date);
  }

  /// Основной метод: возвращает курсы И дату, к которой они относятся.
  /// Подпись «Курсы на …» в карточке должна строиться по этой дате.
  Future<({Map<String, double> rates, DateTime rateDate})> fetchRatesWithDate(
    DateTime date,
  ) async {
    await CachedRates.ensureLoaded();

    try {
      final response = await http.get(Uri.parse(_archiveUrl(date)));

      if (response.statusCode == 200) {
        final (rates, actualDate) = _parseResponse(
          json.decode(response.body),
          date,
        );
        // Кэшируем под дату, которая реально указана в ответе ЦБ,
        // а не под запрошенную — иначе выходные «присвоят» пятничный курс
        CachedRates.update(actualDate, rates);
        CachedRates.lastFetchTime = DateTime.now();
        return (rates: rates, rateDate: actualDate);
      } else if (response.statusCode == 404) {
        return await _fetchClosestAvailableRatesDetailed(date);
      } else {
        throw Exception('HTTP error: ${response.statusCode}');
      }
    } catch (e) {
      // Нет интернета — фолбэк с учётом направления даты
      return _offlineFallback(date);
    }
  }

  /// Поиск ближайшего предыдущего рабочего дня ПО СЕТИ, без рекурсии.
  /// Возвращает найденные курсы вместе с реальной датой курса.
  Future<({Map<String, double> rates, DateTime rateDate})>
  _fetchClosestAvailableRatesDetailed(DateTime date) async {
    for (int i = 1; i <= 7; i++) {
      final d = date.subtract(Duration(days: i));
      try {
        final response = await http.get(Uri.parse(_archiveUrl(d)));
        if (response.statusCode == 200) {
          final (rates, actualDate) = _parseResponse(
            json.decode(response.body),
            d,
          );
          CachedRates.update(actualDate, rates);
          CachedRates.lastFetchTime = DateTime.now();
          return (rates: rates, rateDate: actualDate);
        }
      } catch (_) {
        break; // сеть пропала — прекращаем поиск по дням
      }
    }

    return _offlineFallback(date);
  }

  Future<Map<String, double>> fetchCurrentRates() async {
    final response = await http.get(
      Uri.parse('https://www.cbr-xml-daily.ru/daily_json.js'),
    );
    if (response.statusCode == 200) {
      final (rates, actualDate) = _parseResponse(
        json.decode(response.body),
        DateTime.now(),
      );
      CachedRates.update(actualDate, rates);
      CachedRates.lastFetchTime = DateTime.now();
      return rates;
    }
    throw Exception('HTTP error: ${response.statusCode}');
  }
}
