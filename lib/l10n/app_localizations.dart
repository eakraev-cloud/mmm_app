import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_ru.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates = <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en'),
    Locale('ru')
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Work Cal'**
  String get appTitle;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @lightTheme.
  ///
  /// In en, this message translates to:
  /// **'Light Theme'**
  String get lightTheme;

  /// No description provided for @darkTheme.
  ///
  /// In en, this message translates to:
  /// **'Dark Theme'**
  String get darkTheme;

  /// No description provided for @systemTheme.
  ///
  /// In en, this message translates to:
  /// **'System Theme'**
  String get systemTheme;

  /// No description provided for @customTheme.
  ///
  /// In en, this message translates to:
  /// **'Custom Color'**
  String get customTheme;

  /// No description provided for @currency.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get currency;

  /// No description provided for @selectCurrency.
  ///
  /// In en, this message translates to:
  /// **'Select Currency'**
  String get selectCurrency;

  /// No description provided for @selectTime.
  ///
  /// In en, this message translates to:
  /// **'Select Time'**
  String get selectTime;

  /// No description provided for @colorPicker.
  ///
  /// In en, this message translates to:
  /// **'Color Picker'**
  String get colorPicker;

  /// No description provided for @apply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get apply;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @weekend.
  ///
  /// In en, this message translates to:
  /// **'Weekend'**
  String get weekend;

  /// No description provided for @holiday.
  ///
  /// In en, this message translates to:
  /// **'Holiday'**
  String get holiday;

  /// No description provided for @workShift.
  ///
  /// In en, this message translates to:
  /// **'Work Shift'**
  String get workShift;

  /// No description provided for @createSchedule.
  ///
  /// In en, this message translates to:
  /// **'Select a date'**
  String get createSchedule;

  /// No description provided for @dayOff.
  ///
  /// In en, this message translates to:
  /// **'Day Off'**
  String get dayOff;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @maxDoubleClicksReached.
  ///
  /// In en, this message translates to:
  /// **'Maximum double-clicks reached. Tap the date.'**
  String get maxDoubleClicksReached;

  /// No description provided for @weekendSettingsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Weekend settings are not available'**
  String get weekendSettingsUnavailable;

  /// No description provided for @shiftLimitReached.
  ///
  /// In en, this message translates to:
  /// **'Limit reached: cannot create a 7th work shift'**
  String get shiftLimitReached;

  /// No description provided for @holidayAlreadySelected.
  ///
  /// In en, this message translates to:
  /// **'Holiday is already selected. Tap the date to confirm.'**
  String get holidayAlreadySelected;

  /// No description provided for @offDays.
  ///
  /// In en, this message translates to:
  /// **'off'**
  String get offDays;

  /// No description provided for @shifts.
  ///
  /// In en, this message translates to:
  /// **'shifts'**
  String get shifts;

  /// No description provided for @days.
  ///
  /// In en, this message translates to:
  /// **'days'**
  String get days;

  /// No description provided for @currencyRUB.
  ///
  /// In en, this message translates to:
  /// **'Russian Ruble'**
  String get currencyRUB;

  /// No description provided for @currencySymbolRUB.
  ///
  /// In en, this message translates to:
  /// **'₽'**
  String get currencySymbolRUB;

  /// No description provided for @currencyUSD.
  ///
  /// In en, this message translates to:
  /// **'US Dollar'**
  String get currencyUSD;

  /// No description provided for @currencySymbolUSD.
  ///
  /// In en, this message translates to:
  /// **'\$'**
  String get currencySymbolUSD;

  /// No description provided for @currencyEUR.
  ///
  /// In en, this message translates to:
  /// **'Euro'**
  String get currencyEUR;

  /// No description provided for @currencySymbolEUR.
  ///
  /// In en, this message translates to:
  /// **'€'**
  String get currencySymbolEUR;

  /// No description provided for @shiftStartDateBackward.
  ///
  /// In en, this message translates to:
  /// **'Move schedule start one day backward'**
  String get shiftStartDateBackward;

  /// No description provided for @shiftGraphStartOneDayForward.
  ///
  /// In en, this message translates to:
  /// **'Move schedule start one day forward'**
  String get shiftGraphStartOneDayForward;

  /// No description provided for @shiftSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Shift Settings {shiftType}'**
  String shiftSettingsTitle(int shiftType);

  /// No description provided for @timeSettings.
  ///
  /// In en, this message translates to:
  /// **'Time Settings'**
  String get timeSettings;

  /// No description provided for @shiftStart.
  ///
  /// In en, this message translates to:
  /// **'Shift Start:'**
  String get shiftStart;

  /// No description provided for @shiftEnd.
  ///
  /// In en, this message translates to:
  /// **'Shift End:'**
  String get shiftEnd;

  /// No description provided for @breakStart.
  ///
  /// In en, this message translates to:
  /// **'Break Start:'**
  String get breakStart;

  /// No description provided for @breakEnd.
  ///
  /// In en, this message translates to:
  /// **'Break End:'**
  String get breakEnd;

  /// No description provided for @nightHours.
  ///
  /// In en, this message translates to:
  /// **'Night Hours (22:00–06:00)'**
  String get nightHours;

  /// No description provided for @nightMultiplier.
  ///
  /// In en, this message translates to:
  /// **'Night Hours Multiplier'**
  String get nightMultiplier;

  /// No description provided for @overtimeMultiplier.
  ///
  /// In en, this message translates to:
  /// **'Overtime Multiplier'**
  String get overtimeMultiplier;

  /// No description provided for @shiftColor.
  ///
  /// In en, this message translates to:
  /// **'Shift Color'**
  String get shiftColor;

  /// No description provided for @hourlyRate.
  ///
  /// In en, this message translates to:
  /// **'Hourly Rate'**
  String get hourlyRate;

  /// No description provided for @notificationMinutes.
  ///
  /// In en, this message translates to:
  /// **'Notification Minutes'**
  String get notificationMinutes;

  /// No description provided for @noNightHours.
  ///
  /// In en, this message translates to:
  /// **'No Night Hours'**
  String get noNightHours;

  /// No description provided for @dateFormat.
  ///
  /// In en, this message translates to:
  /// **'d MMM yyyy'**
  String get dateFormat;

  /// No description provided for @monthFormat.
  ///
  /// In en, this message translates to:
  /// **'MMMM yyyy'**
  String get monthFormat;

  /// No description provided for @january.
  ///
  /// In en, this message translates to:
  /// **'January'**
  String get january;

  /// No description provided for @february.
  ///
  /// In en, this message translates to:
  /// **'February'**
  String get february;

  /// No description provided for @march.
  ///
  /// In en, this message translates to:
  /// **'March'**
  String get march;

  /// No description provided for @april.
  ///
  /// In en, this message translates to:
  /// **'April'**
  String get april;

  /// No description provided for @may.
  ///
  /// In en, this message translates to:
  /// **'May'**
  String get may;

  /// No description provided for @june.
  ///
  /// In en, this message translates to:
  /// **'June'**
  String get june;

  /// No description provided for @july.
  ///
  /// In en, this message translates to:
  /// **'July'**
  String get july;

  /// No description provided for @august.
  ///
  /// In en, this message translates to:
  /// **'August'**
  String get august;

  /// No description provided for @september.
  ///
  /// In en, this message translates to:
  /// **'September'**
  String get september;

  /// No description provided for @october.
  ///
  /// In en, this message translates to:
  /// **'October'**
  String get october;

  /// No description provided for @november.
  ///
  /// In en, this message translates to:
  /// **'November'**
  String get november;

  /// No description provided for @december.
  ///
  /// In en, this message translates to:
  /// **'December'**
  String get december;

  /// No description provided for @monday.
  ///
  /// In en, this message translates to:
  /// **'Mon'**
  String get monday;

  /// No description provided for @tuesday.
  ///
  /// In en, this message translates to:
  /// **'Tue'**
  String get tuesday;

  /// No description provided for @wednesday.
  ///
  /// In en, this message translates to:
  /// **'Wed'**
  String get wednesday;

  /// No description provided for @thursday.
  ///
  /// In en, this message translates to:
  /// **'Thu'**
  String get thursday;

  /// No description provided for @friday.
  ///
  /// In en, this message translates to:
  /// **'Fri'**
  String get friday;

  /// No description provided for @saturday.
  ///
  /// In en, this message translates to:
  /// **'Sat'**
  String get saturday;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @sunday.
  ///
  /// In en, this message translates to:
  /// **'Sun'**
  String get sunday;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @alarm.
  ///
  /// In en, this message translates to:
  /// **'Alarm'**
  String get alarm;

  /// No description provided for @alarm_on.
  ///
  /// In en, this message translates to:
  /// **'Alarm Enabled'**
  String get alarm_on;

  /// No description provided for @alarm_off.
  ///
  /// In en, this message translates to:
  /// **'Alarm Disabled'**
  String get alarm_off;

  /// No description provided for @monthsColumn.
  ///
  /// In en, this message translates to:
  /// **'Months'**
  String get monthsColumn;

  /// No description provided for @totalPiecework.
  ///
  /// In en, this message translates to:
  /// **'Total (Piecework)'**
  String get totalPiecework;

  /// No description provided for @tariffNightOvertime.
  ///
  /// In en, this message translates to:
  /// **'Tariff (N/OT)'**
  String get tariffNightOvertime;

  /// No description provided for @noDataForYear.
  ///
  /// In en, this message translates to:
  /// **'No data for {year}'**
  String noDataForYear(int year);

  /// No description provided for @advertising.
  ///
  /// In en, this message translates to:
  /// **'Advertising'**
  String get advertising;

  /// No description provided for @futureDateEditUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Future date: editing is not available'**
  String get futureDateEditUnavailable;

  /// No description provided for @shiftNumber.
  ///
  /// In en, this message translates to:
  /// **'Shift {shiftType}'**
  String shiftNumber(int shiftType);

  /// No description provided for @workingDay.
  ///
  /// In en, this message translates to:
  /// **'Working Day'**
  String get workingDay;

  /// No description provided for @currencyRatesOn.
  ///
  /// In en, this message translates to:
  /// **'Currency rates on {date}'**
  String currencyRatesOn(String date);

  /// No description provided for @workHoursLabel.
  ///
  /// In en, this message translates to:
  /// **'Work Hours'**
  String get workHoursLabel;

  /// No description provided for @tariffLabel.
  ///
  /// In en, this message translates to:
  /// **'Tariff'**
  String get tariffLabel;

  /// No description provided for @error.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get error;

  /// No description provided for @shiftNotFound.
  ///
  /// In en, this message translates to:
  /// **'Shift not found'**
  String get shiftNotFound;

  /// No description provided for @ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @holidayNewYear.
  ///
  /// In en, this message translates to:
  /// **'New Year'**
  String get holidayNewYear;

  /// No description provided for @holidayNewYearHolidays.
  ///
  /// In en, this message translates to:
  /// **'New Year Holidays'**
  String get holidayNewYearHolidays;

  /// No description provided for @holidayChristmas.
  ///
  /// In en, this message translates to:
  /// **'Christmas'**
  String get holidayChristmas;

  /// No description provided for @holidayDefenderDay.
  ///
  /// In en, this message translates to:
  /// **'Defender of the Fatherland Day'**
  String get holidayDefenderDay;

  /// No description provided for @holidayWomensDay.
  ///
  /// In en, this message translates to:
  /// **'International Women\'s Day'**
  String get holidayWomensDay;

  /// No description provided for @holidaySpringLabor.
  ///
  /// In en, this message translates to:
  /// **'Spring and Labor Day'**
  String get holidaySpringLabor;

  /// No description provided for @holidayVictoryDay.
  ///
  /// In en, this message translates to:
  /// **'Victory Day'**
  String get holidayVictoryDay;

  /// No description provided for @holidayRussiaDay.
  ///
  /// In en, this message translates to:
  /// **'Russia Day'**
  String get holidayRussiaDay;

  /// No description provided for @holidayUnityDay.
  ///
  /// In en, this message translates to:
  /// **'Unity Day'**
  String get holidayUnityDay;

  /// No description provided for @holidayGeneric.
  ///
  /// In en, this message translates to:
  /// **'Holiday'**
  String get holidayGeneric;

  /// No description provided for @workTracking.
  ///
  /// In en, this message translates to:
  /// **'Work Tracking'**
  String get workTracking;

  /// No description provided for @workNameColumn.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get workNameColumn;

  /// No description provided for @workQuantityColumn.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get workQuantityColumn;

  /// No description provided for @workPriceColumn.
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get workPriceColumn;

  /// No description provided for @workTotalColumn.
  ///
  /// In en, this message translates to:
  /// **'Total:'**
  String get workTotalColumn;

  /// No description provided for @enterWorkName.
  ///
  /// In en, this message translates to:
  /// **'Enter work name'**
  String get enterWorkName;

  /// No description provided for @priceNotFound.
  ///
  /// In en, this message translates to:
  /// **'Price not found — enter manually'**
  String get priceNotFound;

  /// No description provided for @invalidWorkData.
  ///
  /// In en, this message translates to:
  /// **'Invalid data: please check name, price, and quantity'**
  String get invalidWorkData;

  /// No description provided for @workAdded.
  ///
  /// In en, this message translates to:
  /// **'Work added!'**
  String get workAdded;

  /// No description provided for @dataUpdated.
  ///
  /// In en, this message translates to:
  /// **'Data updated!'**
  String get dataUpdated;

  /// No description provided for @rowRemovedInvalidData.
  ///
  /// In en, this message translates to:
  /// **'Row removed (invalid data)'**
  String get rowRemovedInvalidData;

  /// No description provided for @rowResourcesNotFound.
  ///
  /// In en, this message translates to:
  /// **'Error: row resources not found'**
  String get rowResourcesNotFound;

  /// No description provided for @saveError.
  ///
  /// In en, this message translates to:
  /// **'Failed to save data'**
  String get saveError;

  /// No description provided for @workDateColumn.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get workDateColumn;

  /// No description provided for @hoursNightOvertime.
  ///
  /// In en, this message translates to:
  /// **'Hours (N/OT)'**
  String get hoursNightOvertime;

  /// No description provided for @noWorksForMonth.
  ///
  /// In en, this message translates to:
  /// **'No work records for this month'**
  String get noWorksForMonth;

  /// No description provided for @hoursWorkedLabel.
  ///
  /// In en, this message translates to:
  /// **'Hours worked'**
  String get hoursWorkedLabel;

  /// No description provided for @totalLabel.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get totalLabel;

  /// No description provided for @greeting.
  ///
  /// In en, this message translates to:
  /// **'Hello'**
  String get greeting;

  /// No description provided for @totalAmountLabel.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get totalAmountLabel;

  /// No description provided for @rowDeleted.
  ///
  /// In en, this message translates to:
  /// **'Row deleted (invalid data)'**
  String get rowDeleted;

  /// No description provided for @invalidData.
  ///
  /// In en, this message translates to:
  /// **'Invalid data: check name, price and quantity'**
  String get invalidData;

  /// No description provided for @youHave.
  ///
  /// In en, this message translates to:
  /// **'You have: '**
  String get youHave;

  /// No description provided for @languageRu.
  ///
  /// In en, this message translates to:
  /// **'Russian'**
  String get languageRu;

  /// No description provided for @languageEn.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEn;

  /// No description provided for @languageDe.
  ///
  /// In en, this message translates to:
  /// **'German'**
  String get languageDe;

  /// No description provided for @adPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Ad banner (90 px)'**
  String get adPlaceholder;

  /// No description provided for @accessLimited.
  ///
  /// In en, this message translates to:
  /// **'Access limited'**
  String get accessLimited;

  /// No description provided for @accessLimitedMessage.
  ///
  /// In en, this message translates to:
  /// **'To do this, watch a short ad or get Premium.'**
  String get accessLimitedMessage;

  /// No description provided for @watchAd.
  ///
  /// In en, this message translates to:
  /// **'Watch ad'**
  String get watchAd;

  /// No description provided for @premiumLabel.
  ///
  /// In en, this message translates to:
  /// **'Premium'**
  String get premiumLabel;

  /// No description provided for @premiumTitle.
  ///
  /// In en, this message translates to:
  /// **'Premium'**
  String get premiumTitle;

  /// No description provided for @browserError.
  ///
  /// In en, this message translates to:
  /// **'Could not open the browser'**
  String get browserError;

  /// No description provided for @premiumActivated.
  ///
  /// In en, this message translates to:
  /// **'Premium activated! Thanks for your support 💛'**
  String get premiumActivated;

  /// No description provided for @invalidCode.
  ///
  /// In en, this message translates to:
  /// **'Invalid code. Check the format — digits and hyphens, no spaces.'**
  String get invalidCode;

  /// No description provided for @premiumActive.
  ///
  /// In en, this message translates to:
  /// **'Premium is active'**
  String get premiumActive;

  /// No description provided for @validUntil.
  ///
  /// In en, this message translates to:
  /// **'Valid until {date}.'**
  String validUntil(String date);

  /// No description provided for @premiumAllOpen.
  ///
  /// In en, this message translates to:
  /// **'All premium features are unlocked. You can renew anytime — a new period adds to the current one.'**
  String get premiumAllOpen;

  /// No description provided for @trialActive.
  ///
  /// In en, this message translates to:
  /// **'Trial period is active'**
  String get trialActive;

  /// No description provided for @trialFreeUntil.
  ///
  /// In en, this message translates to:
  /// **'Work entry is free until {date}. Get Premium now — and after the trial ends, nothing changes.'**
  String trialFreeUntil(String date);

  /// No description provided for @premiumWorkCal.
  ///
  /// In en, this message translates to:
  /// **'Work Cal Premium'**
  String get premiumWorkCal;

  /// No description provided for @featureAdFreeEntry.
  ///
  /// In en, this message translates to:
  /// **'Ad-free entry'**
  String get featureAdFreeEntry;

  /// No description provided for @featureAdFreeEntryDesc.
  ///
  /// In en, this message translates to:
  /// **'After the trial, every work entry shows an ad. With premium — no ads, for the whole subscription'**
  String get featureAdFreeEntryDesc;

  /// No description provided for @featureNoAds.
  ///
  /// In en, this message translates to:
  /// **'No ads'**
  String get featureNoAds;

  /// No description provided for @featureNoAdsDesc.
  ///
  /// In en, this message translates to:
  /// **'No rewarded videos or banners'**
  String get featureNoAdsDesc;

  /// No description provided for @featureStats.
  ///
  /// In en, this message translates to:
  /// **'Extended statistics'**
  String get featureStats;

  /// No description provided for @featureStatsDesc.
  ///
  /// In en, this message translates to:
  /// **'Earnings by month and year'**
  String get featureStatsDesc;

  /// No description provided for @choosePeriod.
  ///
  /// In en, this message translates to:
  /// **'Choose a period'**
  String get choosePeriod;

  /// No description provided for @monthsShort.
  ///
  /// In en, this message translates to:
  /// **'{m} mo.'**
  String monthsShort(int m);

  /// No description provided for @priceLine.
  ///
  /// In en, this message translates to:
  /// **'{price} ₽ for {months} mo.'**
  String priceLine(num price, int months);

  /// No description provided for @payButton.
  ///
  /// In en, this message translates to:
  /// **'Pay'**
  String get payButton;

  /// No description provided for @prodamusNote.
  ///
  /// In en, this message translates to:
  /// **'Payment goes through a secure Prodamus page. After payment you will receive an activation code.'**
  String get prodamusNote;

  /// No description provided for @renewByCode.
  ///
  /// In en, this message translates to:
  /// **'Renew with a code'**
  String get renewByCode;

  /// No description provided for @haveCode.
  ///
  /// In en, this message translates to:
  /// **'Already have a code?'**
  String get haveCode;

  /// No description provided for @activationCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Activation code'**
  String get activationCodeLabel;

  /// No description provided for @codeHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 12-42-a1b2c3d4e5f6'**
  String get codeHint;

  /// No description provided for @activateButton.
  ///
  /// In en, this message translates to:
  /// **'Activate'**
  String get activateButton;

  /// No description provided for @codePersistNote.
  ///
  /// In en, this message translates to:
  /// **'The code is stored in the app. If you reinstall, enter it again — it stays valid.'**
  String get codePersistNote;

  /// No description provided for @trialEnded.
  ///
  /// In en, this message translates to:
  /// **'Trial period has ended'**
  String get trialEnded;

  /// No description provided for @trialEndedMessage.
  ///
  /// In en, this message translates to:
  /// **'Each new work entry comes after a short ad, or get Premium to enter without limits.'**
  String get trialEndedMessage;

  /// No description provided for @adLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading ad…'**
  String get adLoading;

  /// No description provided for @accessUnlocked.
  ///
  /// In en, this message translates to:
  /// **'Access unlocked — you can add a row'**
  String get accessUnlocked;

  /// No description provided for @adUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Ad is unavailable — try again later'**
  String get adUnavailable;

  /// No description provided for @premiumTapHint.
  ///
  /// In en, this message translates to:
  /// **'Premium — tap here'**
  String get premiumTapHint;

  /// No description provided for @monthViewLimitedMessage.
  ///
  /// In en, this message translates to:
  /// **'Month view is available after a short ad or with a Premium subscription.'**
  String get monthViewLimitedMessage;

  /// No description provided for @trialEndingSoonTitle.
  ///
  /// In en, this message translates to:
  /// **'Trial ends soon'**
  String get trialEndingSoonTitle;

  /// No description provided for @trialEndingSoonBody.
  ///
  /// In en, this message translates to:
  /// **'The trial period ends in {days, plural, one{{days} day} other{{days} days}}. Get Premium now — and after it ends, nothing changes.'**
  String trialEndingSoonBody(int days);
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['de', 'en', 'ru'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {


  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de': return AppLocalizationsDe();
    case 'en': return AppLocalizationsEn();
    case 'ru': return AppLocalizationsRu();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.'
  );
}
