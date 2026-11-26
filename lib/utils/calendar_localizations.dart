import 'package:flutter/material.dart';
import 'package:mmm_app/l10n/app_localizations.dart';

/// Язык fallback-данных, когда контекст недоступен
/// или требуется принудительный язык.
enum FallbackLang { ru, en, de }

class CalendarLocalizations {
  // --- Русские fallback (для РФ) ---
  static const List<String> _fallbackRuMonths = [
    'Январь',
    'Февраль',
    'Март',
    'Апрель',
    'Май',
    'Июнь',
    'Июль',
    'Август',
    'Сентябрь',
    'Октябрь',
    'Ноябрь',
    'Декабрь',
  ];

  static const List<String> _fallbackRuWeekdaysShort = [
    'Пн',
    'Вт',
    'Ср',
    'Чт',
    'Пт',
    'Сб',
    'Вс',
  ];

  // --- Английские fallback (для EN) ---
  static const List<String> _fallbackEnMonths = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static const List<String> _fallbackEnWeekdaysShort = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  // --- Немецкие fallback (для DE) ---
  static const List<String> _fallbackDeMonths = [
    'Januar',
    'Februar',
    'März',
    'April',
    'Mai',
    'Juni',
    'Juli',
    'August',
    'September',
    'Oktober',
    'November',
    'Dezember',
  ];

  static const List<String> _fallbackDeWeekdaysShort = [
    'Mo',
    'Di',
    'Mi',
    'Do',
    'Fr',
    'Sa',
    'So',
  ];

  static List<String> _monthsFor(FallbackLang lang) => switch (lang) {
    FallbackLang.en => _fallbackEnMonths,
    FallbackLang.de => _fallbackDeMonths,
    FallbackLang.ru => _fallbackRuMonths,
  };

  static List<String> _weekdaysFor(FallbackLang lang) => switch (lang) {
    FallbackLang.en => _fallbackEnWeekdaysShort,
    FallbackLang.de => _fallbackDeWeekdaysShort,
    FallbackLang.ru => _fallbackRuWeekdaysShort,
  };

  /// Язык интерфейса приложения, когда BuildContext недоступен.
  static FallbackLang currentLang() {
    final code = WidgetsBinding.instance.platformDispatcher.locale.languageCode;
    return switch (code) {
      'en' => FallbackLang.en,
      'de' => FallbackLang.de,
      _ => FallbackLang.ru,
    };
  }

  /// Получить месяц по номеру БЕЗ контекста.
  /// [lang] — явный язык; если не задан, берётся язык интерфейса.
  /// [useEnglish] — устаревший параметр, оставлен для совместимости
  /// со старыми вызовами; если передан true, эквивалентен lang: en.
  static String getMonthNameSafe(
    int month, {
    FallbackLang? lang,
    bool useEnglish = false,
  }) {
    final effective = useEnglish ? FallbackLang.en : (lang ?? currentLang());
    final list = _monthsFor(effective);
    if (month < 1 || month > list.length) return 'Invalid month';
    return list[month - 1];
  }

  /// Список месяцев БЕЗ контекста. По умолчанию — язык интерфейса.
  static List<String> getMonthNamesSafe({
    FallbackLang? lang,
    bool useEnglish = false,
  }) {
    final effective = useEnglish ? FallbackLang.en : (lang ?? currentLang());
    return List.unmodifiable(_monthsFor(effective));
  }

  /// Дни недели БЕЗ контекста (с понедельника).
  static List<String> getWeekdaysSafe({
    FallbackLang? lang,
    bool useEnglish = false,
  }) {
    final effective = useEnglish ? FallbackLang.en : (lang ?? currentLang());
    return List.unmodifiable(_weekdaysFor(effective));
  }

  /// Основная версия с контекстом (только в UI, где есть Localizations).
  /// [forceEnglish] — устаревший параметр, оставлен для совместимости:
  /// использует английский fallback вместо AppLocalizations.
  /// [lang] — если задан, принудительно берёт fallback нужного языка.
  static String getMonthName(
    int month,
    BuildContext context, {
    bool forceEnglish = false,
    FallbackLang? lang,
  }) {
    final effective = forceEnglish ? FallbackLang.en : lang;
    if (effective != null) {
      final list = _monthsFor(effective);
      if (month < 1 || month > list.length) return 'Invalid month';
      return list[month - 1];
    }

    final localizations = AppLocalizations.of(context);
    if (localizations == null) {
      return getMonthNameSafe(month);
    }

    switch (month) {
      case 1:
        return localizations.january;
      case 2:
        return localizations.february;
      case 3:
        return localizations.march;
      case 4:
        return localizations.april;
      case 5:
        return localizations.may;
      case 6:
        return localizations.june;
      case 7:
        return localizations.july;
      case 8:
        return localizations.august;
      case 9:
        return localizations.september;
      case 10:
        return localizations.october;
      case 11:
        return localizations.november;
      case 12:
        return localizations.december;
      default:
        return 'Invalid month';
    }
  }

  static List<String> getMonthNames(
    BuildContext context, {
    bool forceEnglish = false,
    FallbackLang? lang,
  }) {
    final effective = forceEnglish ? FallbackLang.en : lang;
    if (effective != null) {
      return List.unmodifiable(_monthsFor(effective));
    }

    final localizations = AppLocalizations.of(context);
    if (localizations == null) return getMonthNamesSafe();

    return [
      localizations.january,
      localizations.february,
      localizations.march,
      localizations.april,
      localizations.may,
      localizations.june,
      localizations.july,
      localizations.august,
      localizations.september,
      localizations.october,
      localizations.november,
      localizations.december,
    ];
  }

  static String formatDate(
    DateTime date,
    BuildContext context, {
    bool forceEnglish = false,
    FallbackLang? lang,
  }) {
    final monthName = getMonthName(
      date.month,
      context,
      forceEnglish: forceEnglish,
      lang: lang,
    );
    return '$monthName ${date.year}';
  }

  /// Неделя начинается с понедельника (RU/EN стандарт для рабочих календарей).
  static List<String> getWeekdays(
    BuildContext context, {
    bool forceEnglish = false,
    FallbackLang? lang,
  }) {
    final effective = forceEnglish ? FallbackLang.en : lang;
    if (effective != null) {
      return List.unmodifiable(_weekdaysFor(effective));
    }

    final l = AppLocalizations.of(context);
    if (l == null) return getWeekdaysSafe();

    // Важно: порядок — с понедельника
    return [
      l.monday,
      l.tuesday,
      l.wednesday,
      l.thursday,
      l.friday,
      l.saturday,
      l.sunday,
    ];
  }
}
