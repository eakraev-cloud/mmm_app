// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Work Cal';

  @override
  String get language => 'Language';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get lightTheme => 'Light Theme';

  @override
  String get darkTheme => 'Dark Theme';

  @override
  String get systemTheme => 'System Theme';

  @override
  String get customTheme => 'Custom Color';

  @override
  String get currency => 'Currency';

  @override
  String get selectCurrency => 'Select Currency';

  @override
  String get selectTime => 'Select Time';

  @override
  String get colorPicker => 'Color Picker';

  @override
  String get apply => 'Apply';

  @override
  String get today => 'Today';

  @override
  String get weekend => 'Weekend';

  @override
  String get holiday => 'Holiday';

  @override
  String get workShift => 'Work Shift';

  @override
  String get createSchedule => 'Select a date';

  @override
  String get dayOff => 'Day Off';

  @override
  String get settings => 'Settings';

  @override
  String get maxDoubleClicksReached => 'Maximum double-clicks reached. Tap the date.';

  @override
  String get weekendSettingsUnavailable => 'Weekend settings are not available';

  @override
  String get shiftLimitReached => 'Limit reached: cannot create a 7th work shift';

  @override
  String get holidayAlreadySelected => 'Holiday is already selected. Tap the date to confirm.';

  @override
  String get offDays => 'off';

  @override
  String get shifts => 'shifts';

  @override
  String get days => 'days';

  @override
  String get currencyRUB => 'Russian Ruble';

  @override
  String get currencySymbolRUB => '₽';

  @override
  String get currencyUSD => 'US Dollar';

  @override
  String get currencySymbolUSD => '\$';

  @override
  String get currencyEUR => 'Euro';

  @override
  String get currencySymbolEUR => '€';

  @override
  String get shiftStartDateBackward => 'Move schedule start one day backward';

  @override
  String get shiftGraphStartOneDayForward => 'Move schedule start one day forward';

  @override
  String shiftSettingsTitle(int shiftType) {
    return 'Shift Settings $shiftType';
  }

  @override
  String get timeSettings => 'Time Settings';

  @override
  String get shiftStart => 'Shift Start:';

  @override
  String get shiftEnd => 'Shift End:';

  @override
  String get breakStart => 'Break Start:';

  @override
  String get breakEnd => 'Break End:';

  @override
  String get nightHours => 'Night Hours (22:00–06:00)';

  @override
  String get nightMultiplier => 'Night Hours Multiplier';

  @override
  String get overtimeMultiplier => 'Overtime Multiplier';

  @override
  String get shiftColor => 'Shift Color';

  @override
  String get hourlyRate => 'Hourly Rate';

  @override
  String get notificationMinutes => 'Notification Minutes';

  @override
  String get noNightHours => 'No Night Hours';

  @override
  String get dateFormat => 'd MMM yyyy';

  @override
  String get monthFormat => 'MMMM yyyy';

  @override
  String get january => 'January';

  @override
  String get february => 'February';

  @override
  String get march => 'March';

  @override
  String get april => 'April';

  @override
  String get may => 'May';

  @override
  String get june => 'June';

  @override
  String get july => 'July';

  @override
  String get august => 'August';

  @override
  String get september => 'September';

  @override
  String get october => 'October';

  @override
  String get november => 'November';

  @override
  String get december => 'December';

  @override
  String get monday => 'Mon';

  @override
  String get tuesday => 'Tue';

  @override
  String get wednesday => 'Wed';

  @override
  String get thursday => 'Thu';

  @override
  String get friday => 'Fri';

  @override
  String get saturday => 'Sat';

  @override
  String get close => 'Close';

  @override
  String get sunday => 'Sun';

  @override
  String get back => 'Back';

  @override
  String get alarm => 'Alarm';

  @override
  String get alarm_on => 'Alarm Enabled';

  @override
  String get alarm_off => 'Alarm Disabled';

  @override
  String get monthsColumn => 'Months';

  @override
  String get totalPiecework => 'Total (Piecework)';

  @override
  String get tariffNightOvertime => 'Tariff (N/OT)';

  @override
  String noDataForYear(int year) {
    return 'No data for $year';
  }

  @override
  String get advertising => 'Advertising';

  @override
  String get futureDateEditUnavailable => 'Future date: editing is not available';

  @override
  String shiftNumber(int shiftType) {
    return 'Shift $shiftType';
  }

  @override
  String get workingDay => 'Working Day';

  @override
  String currencyRatesOn(String date) {
    return 'Currency rates on $date';
  }

  @override
  String get workHoursLabel => 'Work Hours';

  @override
  String get tariffLabel => 'Tariff';

  @override
  String get error => 'Error';

  @override
  String get shiftNotFound => 'Shift not found';

  @override
  String get ok => 'OK';

  @override
  String get holidayNewYear => 'New Year';

  @override
  String get holidayNewYearHolidays => 'New Year Holidays';

  @override
  String get holidayChristmas => 'Christmas';

  @override
  String get holidayDefenderDay => 'Defender of the Fatherland Day';

  @override
  String get holidayWomensDay => 'International Women\'s Day';

  @override
  String get holidaySpringLabor => 'Spring and Labor Day';

  @override
  String get holidayVictoryDay => 'Victory Day';

  @override
  String get holidayRussiaDay => 'Russia Day';

  @override
  String get holidayUnityDay => 'Unity Day';

  @override
  String get holidayGeneric => 'Holiday';

  @override
  String get workTracking => 'Work Tracking';

  @override
  String get workNameColumn => 'Name';

  @override
  String get workQuantityColumn => 'Quantity';

  @override
  String get workPriceColumn => 'Price';

  @override
  String get workTotalColumn => 'Total:';

  @override
  String get enterWorkName => 'Enter work name';

  @override
  String get priceNotFound => 'Price not found — enter manually';

  @override
  String get invalidWorkData => 'Invalid data: please check name, price, and quantity';

  @override
  String get workAdded => 'Work added!';

  @override
  String get dataUpdated => 'Data updated!';

  @override
  String get rowRemovedInvalidData => 'Row removed (invalid data)';

  @override
  String get rowResourcesNotFound => 'Error: row resources not found';

  @override
  String get saveError => 'Failed to save data';

  @override
  String get workDateColumn => 'Date';

  @override
  String get hoursNightOvertime => 'Hours (N/OT)';

  @override
  String get noWorksForMonth => 'No work records for this month';

  @override
  String get hoursWorkedLabel => 'Hours worked';

  @override
  String get totalLabel => 'Total';

  @override
  String get greeting => 'Hello';

  @override
  String get totalAmountLabel => 'Total';

  @override
  String get rowDeleted => 'Row deleted (invalid data)';

  @override
  String get invalidData => 'Invalid data: check name, price and quantity';

  @override
  String get youHave => 'You have: ';

  @override
  String get languageRu => 'Russian';

  @override
  String get languageEn => 'English';

  @override
  String get languageDe => 'German';

  @override
  String get adPlaceholder => 'Ad banner (90 px)';

  @override
  String get accessLimited => 'Access limited';

  @override
  String get accessLimitedMessage => 'To do this, watch a short ad or get Premium.';

  @override
  String get watchAd => 'Watch ad';

  @override
  String get premiumLabel => 'Premium';

  @override
  String get premiumTitle => 'Premium';

  @override
  String get browserError => 'Could not open the browser';

  @override
  String get premiumActivated => 'Premium activated! Thanks for your support 💛';

  @override
  String get invalidCode => 'Invalid code. Check the format — digits and hyphens, no spaces.';

  @override
  String get premiumActive => 'Premium is active';

  @override
  String validUntil(String date) {
    return 'Valid until $date.';
  }

  @override
  String get premiumAllOpen => 'All premium features are unlocked. You can renew anytime — a new period adds to the current one.';

  @override
  String get trialActive => 'Trial period is active';

  @override
  String trialFreeUntil(String date) {
    return 'Work entry is free until $date. Get Premium now — and after the trial ends, nothing changes.';
  }

  @override
  String get premiumWorkCal => 'Work Cal Premium';

  @override
  String get featureAdFreeEntry => 'Ad-free entry';

  @override
  String get featureAdFreeEntryDesc => 'After the trial, every work entry shows an ad. With premium — no ads, for the whole subscription';

  @override
  String get featureNoAds => 'No ads';

  @override
  String get featureNoAdsDesc => 'No rewarded videos or banners';

  @override
  String get featureStats => 'Extended statistics';

  @override
  String get featureStatsDesc => 'Earnings by month and year';

  @override
  String get choosePeriod => 'Choose a period';

  @override
  String monthsShort(int m) {
    return '$m mo.';
  }

  @override
  String priceLine(num price, int months) {
    return '$price ₽ for $months mo.';
  }

  @override
  String get payButton => 'Pay';

  @override
  String get prodamusNote => 'Payment goes through a secure Prodamus page. After payment you will receive an activation code.';

  @override
  String get renewByCode => 'Renew with a code';

  @override
  String get haveCode => 'Already have a code?';

  @override
  String get activationCodeLabel => 'Activation code';

  @override
  String get codeHint => 'e.g. 12-42-a1b2c3d4e5f6';

  @override
  String get activateButton => 'Activate';

  @override
  String get codePersistNote => 'The code is stored in the app. If you reinstall, enter it again — it stays valid.';

  @override
  String get trialEnded => 'Trial period has ended';

  @override
  String get trialEndedMessage => 'Each new work entry comes after a short ad, or get Premium to enter without limits.';

  @override
  String get adLoading => 'Loading ad…';

  @override
  String get accessUnlocked => 'Access unlocked — you can add a row';

  @override
  String get adUnavailable => 'Ad is unavailable — try again later';

  @override
  String get premiumTapHint => 'Premium — tap here';

  @override
  String get monthViewLimitedMessage => 'Month view is available after a short ad or with a Premium subscription.';

  @override
  String get trialEndingSoonTitle => 'Trial ends soon';

  @override
  String trialEndingSoonBody(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '$days day',
    );
    return 'The trial period ends in $_temp0. Get Premium now — and after it ends, nothing changes.';
  }
}
