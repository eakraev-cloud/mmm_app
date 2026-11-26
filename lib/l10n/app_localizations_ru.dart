// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get appTitle => 'Work Cal';

  @override
  String get language => 'Выбор языка';

  @override
  String get cancel => 'Отмена';

  @override
  String get save => 'Сохранить';

  @override
  String get lightTheme => 'Светлая тема';

  @override
  String get darkTheme => 'Тёмная тема';

  @override
  String get systemTheme => 'Тема системы';

  @override
  String get customTheme => 'Свой цвет';

  @override
  String get currency => 'Валюта';

  @override
  String get selectCurrency => 'Выберите валюту';

  @override
  String get selectTime => 'Выберите время';

  @override
  String get colorPicker => 'Выбор цвета';

  @override
  String get apply => 'Применить';

  @override
  String get today => 'Сегодня';

  @override
  String get weekend => 'Выходной';

  @override
  String get holiday => 'Праздник';

  @override
  String get workShift => 'Рабочая смена';

  @override
  String get createSchedule => 'Выберите дату';

  @override
  String get dayOff => 'Выходной день';

  @override
  String get settings => 'Настройки';

  @override
  String get maxDoubleClicksReached => 'Максимальное количество двойных кликов достигнуто. Нажмите на дату.';

  @override
  String get weekendSettingsUnavailable => 'Настройки для выходных дней недоступны';

  @override
  String get shiftLimitReached => 'Достигнут лимит: нельзя создать 7‑ю рабочую смену';

  @override
  String get holidayAlreadySelected => 'Выходной уже выбран. Нажмите на дату для подтверждения.';

  @override
  String get offDays => 'вх';

  @override
  String get shifts => 'см';

  @override
  String get days => 'дн';

  @override
  String get currencyRUB => 'Российский рубль';

  @override
  String get currencySymbolRUB => '₽';

  @override
  String get currencyUSD => 'Доллар США';

  @override
  String get currencySymbolUSD => '\$';

  @override
  String get currencyEUR => 'Евро';

  @override
  String get currencySymbolEUR => '€';

  @override
  String get shiftStartDateBackward => 'Сдвинуть начало графика на день назад';

  @override
  String get shiftGraphStartOneDayForward => 'Сдвинуть начало графика на день вперёд';

  @override
  String shiftSettingsTitle(int shiftType) {
    return 'Настройки смены $shiftType';
  }

  @override
  String get timeSettings => 'Временные параметры';

  @override
  String get shiftStart => 'Начало смены:';

  @override
  String get shiftEnd => 'Конец смены:';

  @override
  String get breakStart => 'Начало перерыва:';

  @override
  String get breakEnd => 'Конец перерыва:';

  @override
  String get nightHours => 'Ночные часы (22:00–06:00)';

  @override
  String get nightMultiplier => 'Коэф-т ночных часов';

  @override
  String get overtimeMultiplier => 'Коэф-т сверхурочных';

  @override
  String get shiftColor => 'Цвет смены';

  @override
  String get hourlyRate => 'Тариф за час';

  @override
  String get notificationMinutes => 'Минуты уведомления';

  @override
  String get noNightHours => 'Нет ночных';

  @override
  String get dateFormat => 'd MMM yyyy';

  @override
  String get monthFormat => 'MMMM yyyy';

  @override
  String get january => 'Январь';

  @override
  String get february => 'Февраль';

  @override
  String get march => 'Март';

  @override
  String get april => 'Апрель';

  @override
  String get may => 'Май';

  @override
  String get june => 'Июнь';

  @override
  String get july => 'Июль';

  @override
  String get august => 'Август';

  @override
  String get september => 'Сентябрь';

  @override
  String get october => 'Октябрь';

  @override
  String get november => 'Ноябрь';

  @override
  String get december => 'Декабрь';

  @override
  String get monday => 'Пн';

  @override
  String get tuesday => 'Вт';

  @override
  String get wednesday => 'Ср';

  @override
  String get thursday => 'Чт';

  @override
  String get friday => 'Пт';

  @override
  String get saturday => 'Сб';

  @override
  String get close => 'Закрыть';

  @override
  String get sunday => 'Вс';

  @override
  String get back => 'Назад';

  @override
  String get alarm => 'Будильник';

  @override
  String get alarm_on => 'Будильник включён';

  @override
  String get alarm_off => 'Будильник выключен';

  @override
  String get monthsColumn => 'Месяцы';

  @override
  String get totalPiecework => 'Итого (сдельная)';

  @override
  String get tariffNightOvertime => 'По тарифу (ноч) (свх)';

  @override
  String noDataForYear(int year) {
    return 'Нет данных за $year год';
  }

  @override
  String get advertising => 'Реклама';

  @override
  String get futureDateEditUnavailable => 'Будущая дата — редактирование недоступно';

  @override
  String shiftNumber(int shiftType) {
    return 'Смена $shiftType';
  }

  @override
  String get workingDay => 'Рабочий день';

  @override
  String currencyRatesOn(String date) {
    return 'Курсы валют на $date';
  }

  @override
  String get workHoursLabel => 'Рабочие часы';

  @override
  String get tariffLabel => 'По тарифу';

  @override
  String get error => 'Ошибка';

  @override
  String get shiftNotFound => 'Смена не найдена';

  @override
  String get ok => 'OK';

  @override
  String get holidayNewYear => 'Новый год';

  @override
  String get holidayNewYearHolidays => 'Новогодние каникулы';

  @override
  String get holidayChristmas => 'Рождество Христово';

  @override
  String get holidayDefenderDay => 'День защитника Отечества';

  @override
  String get holidayWomensDay => 'Международный женский день';

  @override
  String get holidaySpringLabor => 'Праздник Весны и Труда';

  @override
  String get holidayVictoryDay => 'День Победы';

  @override
  String get holidayRussiaDay => 'День России';

  @override
  String get holidayUnityDay => 'День народного единства';

  @override
  String get holidayGeneric => 'Праздник';

  @override
  String get workTracking => 'Учёт выполненных работ';

  @override
  String get workNameColumn => 'Наименование';

  @override
  String get workQuantityColumn => 'Кол-во';

  @override
  String get workPriceColumn => 'Цена';

  @override
  String get workTotalColumn => 'Итого:';

  @override
  String get enterWorkName => 'Введите наименование';

  @override
  String get priceNotFound => 'Цена не найдена — введите вручную';

  @override
  String get invalidWorkData => 'Некорректные данные: проверьте название, цену и количество';

  @override
  String get workAdded => 'Работа добавлена!';

  @override
  String get dataUpdated => 'Данные обновлены!';

  @override
  String get rowRemovedInvalidData => 'Строка удалена (некорректные данные)';

  @override
  String get rowResourcesNotFound => 'Ошибка: ресурсы строки не найдены';

  @override
  String get saveError => 'Не удалось сохранить данные';

  @override
  String get workDateColumn => 'Дата';

  @override
  String get hoursNightOvertime => 'Часы (ноч) (свх)';

  @override
  String get noWorksForMonth => 'За этот месяц нет выполненных работ';

  @override
  String get hoursWorkedLabel => 'Отработано часов';

  @override
  String get totalLabel => 'Итого:';

  @override
  String get greeting => 'Привет';

  @override
  String get totalAmountLabel => 'Итого';

  @override
  String get rowDeleted => 'Row deleted (invalid data)';

  @override
  String get invalidData => 'Некорректные данные: проверьте название, цену и количество';

  @override
  String get youHave => 'У вас: ';

  @override
  String get languageRu => 'Русский';

  @override
  String get languageEn => 'Английский';

  @override
  String get languageDe => 'Немецкий';

  @override
  String get adPlaceholder => 'Рекламный блок (90 px)';

  @override
  String get accessLimited => 'Доступ ограничен';

  @override
  String get accessLimitedMessage => 'Чтобы выполнить это действие, посмотрите короткую рекламу или оформите Премиум.';

  @override
  String get watchAd => 'Смотреть рекламу';

  @override
  String get premiumLabel => 'Премиум';

  @override
  String get premiumTitle => 'Премиум';

  @override
  String get browserError => 'Не удалось открыть браузер';

  @override
  String get premiumActivated => 'Премиум активирован! Спасибо за поддержку 💛';

  @override
  String get invalidCode => 'Код не подошёл. Проверьте написание — цифры и дефисы, без пробелов.';

  @override
  String get premiumActive => 'Премиум активен';

  @override
  String validUntil(String date) {
    return 'Действует до $date.';
  }

  @override
  String get premiumAllOpen => 'Все премиум-функции уже открыты. Продлить можно в любой момент — новый период добавится к текущему.';

  @override
  String get trialActive => 'Пробный период активен';

  @override
  String trialFreeUntil(String date) {
    return 'Ввод работ бесплатен до $date. Оформите Премиум сейчас — и после окончания пробного периода ничего не изменится.';
  }

  @override
  String get premiumWorkCal => 'Премиум Work Cal';

  @override
  String get featureAdFreeEntry => 'Ввод без рекламы';

  @override
  String get featureAdFreeEntryDesc => 'После пробного периода каждый ввод работ — через рекламу. С премиумом — без неё, на весь срок подписки';

  @override
  String get featureNoAds => 'Без рекламы';

  @override
  String get featureNoAdsDesc => 'Никаких rewarded-видео и баннеров';

  @override
  String get featureStats => 'Расширенная статистика';

  @override
  String get featureStatsDesc => 'Заработок по месяцам и годам';

  @override
  String get choosePeriod => 'Выберите период';

  @override
  String monthsShort(int m) {
    return '$m мес.';
  }

  @override
  String priceLine(num price, int months) {
    return '$price ₽ на $months мес.';
  }

  @override
  String get payButton => 'Оплатить';

  @override
  String get prodamusNote => 'Оплата проходит на защищённой странице Prodamus. После оплаты вы получите активационный код.';

  @override
  String get renewByCode => 'Продлить по коду';

  @override
  String get haveCode => 'Уже есть код?';

  @override
  String get activationCodeLabel => 'Активационный код';

  @override
  String get codeHint => 'например, 12-42-a1b2c3d4e5f6';

  @override
  String get activateButton => 'Активировать';

  @override
  String get codePersistNote => 'Код сохраняется в приложении. При переустановке введите его ещё раз — он остаётся действительным.';

  @override
  String get trialEnded => 'Пробный период завершён';

  @override
  String get trialEndedMessage => 'Каждый новый ввод работ — после короткой рекламы, или оформите Премиум и вводите без ограничений.';

  @override
  String get adLoading => 'Загрузка рекламы…';

  @override
  String get accessUnlocked => 'Доступ открыт — можно добавить строку';

  @override
  String get adUnavailable => 'Реклама недоступна — попробуйте позже';

  @override
  String get premiumTapHint => 'Премиум — тапните';

  @override
  String get monthViewLimitedMessage => 'Просмотр месяца доступен после короткой рекламы или с подпиской Премиум.';

  @override
  String get trialEndingSoonTitle => 'Пробный период заканчивается';

  @override
  String trialEndingSoonBody(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days дня',
      many: '$days дней',
      few: '$days дня',
      one: '$days день',
    );
    return 'Пробный период закончится через $_temp0. Оформите Премиум сейчас — и после его окончания ничего не изменится.';
  }
}
