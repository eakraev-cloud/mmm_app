// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appTitle => 'Work Cal';

  @override
  String get language => 'Sprachauswahl';

  @override
  String get cancel => 'Abbrechen';

  @override
  String get save => 'Speichern';

  @override
  String get lightTheme => 'Helle Thema';

  @override
  String get darkTheme => 'Dunkle Thema';

  @override
  String get systemTheme => 'Systemthema';

  @override
  String get customTheme => 'Benutzerdefinierte Farbe';

  @override
  String get currency => 'Währung';

  @override
  String get selectCurrency => 'Währung auswählen';

  @override
  String get selectTime => 'Zeit auswählen';

  @override
  String get colorPicker => 'Farbauswahl';

  @override
  String get apply => 'Anwenden';

  @override
  String get today => 'Heute';

  @override
  String get weekend => 'Wochenende';

  @override
  String get holiday => 'Feiertag';

  @override
  String get workShift => 'Arbeitsschicht';

  @override
  String get createSchedule => 'Wählen Sie ein Datum aus';

  @override
  String get dayOff => 'Freier Tag';

  @override
  String get settings => 'Einstellungen';

  @override
  String get maxDoubleClicksReached => 'Maximale Anzahl an Doppelklicks erreicht. Tippen Sie auf das Datum.';

  @override
  String get weekendSettingsUnavailable => 'Einstellungen für Wochenenden sind nicht verfügbar';

  @override
  String get shiftLimitReached => 'Limit erreicht: keine 7. Arbeitsschicht möglich';

  @override
  String get holidayAlreadySelected => 'Feiertag bereits ausgewählt. Tippen Sie auf das Datum, um zu bestätigen.';

  @override
  String get offDays => 'frei';

  @override
  String get shifts => 'Schichten';

  @override
  String get days => 'Tage';

  @override
  String get currencyRUB => 'Russischer Rubel';

  @override
  String get currencySymbolRUB => '₽';

  @override
  String get currencyUSD => 'US-Dollar';

  @override
  String get currencySymbolUSD => '\$';

  @override
  String get currencyEUR => 'Euro';

  @override
  String get currencySymbolEUR => '€';

  @override
  String get shiftStartDateBackward => 'Start des Plans um einen Tag nach hinten verschieben';

  @override
  String get shiftGraphStartOneDayForward => 'Start des Plans um einen Tag nach vorne verschieben';

  @override
  String shiftSettingsTitle(int shiftType) {
    return 'Schichteinstellungen $shiftType';
  }

  @override
  String get timeSettings => 'Zeiteinstellungen';

  @override
  String get shiftStart => 'Beginn der Schicht:';

  @override
  String get shiftEnd => 'Ende der Schicht:';

  @override
  String get breakStart => 'Beginn der Pause:';

  @override
  String get breakEnd => 'Ende der Pause:';

  @override
  String get nightHours => 'Nachtstunden (22:00–06:00)';

  @override
  String get nightMultiplier => 'Multiplikator für Nachtstunden';

  @override
  String get overtimeMultiplier => 'Multiplikator für Überstunden';

  @override
  String get shiftColor => 'Schichtfarbe';

  @override
  String get hourlyRate => 'Stundensatz';

  @override
  String get notificationMinutes => 'Benachrichtigungsminuten';

  @override
  String get noNightHours => 'Keine Nachtstunden';

  @override
  String get dateFormat => 'd MMM yyyy';

  @override
  String get monthFormat => 'MMMM yyyy';

  @override
  String get january => 'Januar';

  @override
  String get february => 'Februar';

  @override
  String get march => 'März';

  @override
  String get april => 'April';

  @override
  String get may => 'Mai';

  @override
  String get june => 'Juni';

  @override
  String get july => 'Juli';

  @override
  String get august => 'August';

  @override
  String get september => 'September';

  @override
  String get october => 'Oktober';

  @override
  String get november => 'November';

  @override
  String get december => 'Dezember';

  @override
  String get monday => 'Mo';

  @override
  String get tuesday => 'Di';

  @override
  String get wednesday => 'Mi';

  @override
  String get thursday => 'Do';

  @override
  String get friday => 'Fr';

  @override
  String get saturday => 'Sa';

  @override
  String get close => 'Schließen';

  @override
  String get sunday => 'So';

  @override
  String get back => 'Zurück';

  @override
  String get alarm => 'Wecker';

  @override
  String get alarm_on => 'Wecker aktiviert';

  @override
  String get alarm_off => 'Wecker deaktiviert';

  @override
  String get monthsColumn => 'Monate';

  @override
  String get totalPiecework => 'Gesamt (Akkord)';

  @override
  String get tariffNightOvertime => 'Tarif (N/Ü)';

  @override
  String noDataForYear(int year) {
    return 'Keine Daten für $year';
  }

  @override
  String get advertising => 'Werbung';

  @override
  String get futureDateEditUnavailable => 'Zukünftiges Datum: Bearbeitung nicht verfügbar';

  @override
  String shiftNumber(int shiftType) {
    return 'Schicht $shiftType';
  }

  @override
  String get workingDay => 'Arbeitstag';

  @override
  String currencyRatesOn(String date) {
    return 'Wechselkurse am $date';
  }

  @override
  String get workHoursLabel => 'Arbeitsstunden';

  @override
  String get tariffLabel => 'Tarif';

  @override
  String get error => 'Fehler';

  @override
  String get shiftNotFound => 'Schicht nicht gefunden';

  @override
  String get ok => 'OK';

  @override
  String get holidayNewYear => 'Neujahr';

  @override
  String get holidayNewYearHolidays => 'Silvester/Neujahrsfeiertage';

  @override
  String get holidayChristmas => 'Weihnachten';

  @override
  String get holidayDefenderDay => 'Tag der Verteidiger des Vaterlandes';

  @override
  String get holidayWomensDay => 'Internationaler Frauentag';

  @override
  String get holidaySpringLabor => 'Tag der Arbeit';

  @override
  String get holidayVictoryDay => 'Siegtag';

  @override
  String get holidayRussiaDay => 'Russlandtag';

  @override
  String get holidayUnityDay => 'Einheitstag';

  @override
  String get holidayGeneric => 'Feiertag';

  @override
  String get workTracking => 'Arbeitsnachweis';

  @override
  String get workNameColumn => 'Bezeichnung';

  @override
  String get workQuantityColumn => 'Menge';

  @override
  String get workPriceColumn => 'Preis';

  @override
  String get workTotalColumn => 'Gesamt:';

  @override
  String get enterWorkName => 'Arbeitsbezeichnung eingeben';

  @override
  String get priceNotFound => 'Preis nicht gefunden — manuell eingeben';

  @override
  String get invalidWorkData => 'Ungültige Daten: bitte Name, Preis und Menge überprüfen';

  @override
  String get workAdded => 'Arbeit hinzugefügt!';

  @override
  String get dataUpdated => 'Daten aktualisiert!';

  @override
  String get rowRemovedInvalidData => 'Zeile entfernt (ungültige Daten)';

  @override
  String get rowResourcesNotFound => 'Fehler: Zeilenressourcen nicht gefunden';

  @override
  String get saveError => 'Datenspeicherung fehlgeschlagen';

  @override
  String get workDateColumn => 'Datum';

  @override
  String get hoursNightOvertime => 'Stunden (N/Ü)';

  @override
  String get noWorksForMonth => 'Keine Arbeitsaufzeichnungen für diesen Monat';

  @override
  String get hoursWorkedLabel => 'Gearbeitete Stunden';

  @override
  String get totalLabel => 'Gesamt';

  @override
  String get greeting => 'Hallo';

  @override
  String get totalAmountLabel => 'Gesamtbetrag';

  @override
  String get rowDeleted => 'Zeile gelöscht (ungültige Daten)';

  @override
  String get invalidData => 'Ungültige Daten: überprüfen Sie Name, Preis und Menge';

  @override
  String get youHave => 'Sie haben: ';

  @override
  String get languageRu => 'Russisch';

  @override
  String get languageEn => 'Englisch';

  @override
  String get languageDe => 'Deutsch';

  @override
  String get adPlaceholder => 'Werbebanner (90 px)';

  @override
  String get accessLimited => 'Zugang eingeschränkt';

  @override
  String get accessLimitedMessage => 'Um diese Aktion auszuführen, sieh dir eine kurze Werbung an oder hol dir Premium.';

  @override
  String get watchAd => 'Werbung ansehen';

  @override
  String get premiumLabel => 'Premium';

  @override
  String get premiumTitle => 'Premium';

  @override
  String get browserError => 'Browser konnte nicht geöffnet werden';

  @override
  String get premiumActivated => 'Premium aktiviert! Danke für deine Unterstützung 💛';

  @override
  String get invalidCode => 'Code ungültig. Prüfe das Format — Ziffern und Bindestriche, ohne Leerzeichen.';

  @override
  String get premiumActive => 'Premium ist aktiv';

  @override
  String validUntil(String date) {
    return 'Gültig bis $date.';
  }

  @override
  String get premiumAllOpen => 'Alle Premium-Funktionen sind freigeschaltet. Verlängerung jederzeit möglich — der neue Zeitraum wird zum aktuellen hinzugefügt.';

  @override
  String get trialActive => 'Probezeit ist aktiv';

  @override
  String trialFreeUntil(String date) {
    return 'Die Arbeitseingabe ist kostenlos bis $date. Hol dir jetzt Premium — nach Ablauf der Probezeit ändert sich nichts.';
  }

  @override
  String get premiumWorkCal => 'Work Cal Premium';

  @override
  String get featureAdFreeEntry => 'Werbefreie Eingabe';

  @override
  String get featureAdFreeEntryDesc => 'Nach der Probezeit zeigt jeder Arbeitseingabe Werbung. Mit Premium — werbefrei, für die gesamte Laufzeit';

  @override
  String get featureNoAds => 'Keine Werbung';

  @override
  String get featureNoAdsDesc => 'Keine Rewarded-Videos und Banner';

  @override
  String get featureStats => 'Erweiterte Statistik';

  @override
  String get featureStatsDesc => 'Verdienst nach Monaten und Jahren';

  @override
  String get choosePeriod => 'Zeitraum wählen';

  @override
  String monthsShort(int m) {
    return '$m Mon.';
  }

  @override
  String priceLine(num price, int months) {
    return '$price ₽ für $months Mon.';
  }

  @override
  String get payButton => 'Bezahlen';

  @override
  String get prodamusNote => 'Die Zahlung läuft über eine sichere Prodamus-Seite. Nach der Zahlung erhältst du einen Aktivierungscode.';

  @override
  String get renewByCode => 'Mit Code verlängern';

  @override
  String get haveCode => 'Code schon vorhanden?';

  @override
  String get activationCodeLabel => 'Aktivierungscode';

  @override
  String get codeHint => 'z. B. 12-42-a1b2c3d4e5f6';

  @override
  String get activateButton => 'Aktivieren';

  @override
  String get codePersistNote => 'Der Code wird in der App gespeichert. Nach Neuinstallation einfach erneut eingeben — er bleibt gültig.';

  @override
  String get trialEnded => 'Probezeit ist beendet';

  @override
  String get trialEndedMessage => 'Jeder neue Arbeitseingang erfolgt nach einer kurzen Werbung, oder holen Sie sich Premium für unbegrenzte Eingaben.';

  @override
  String get adLoading => 'Werbung wird geladen…';

  @override
  String get accessUnlocked => 'Zugang freigeschaltet — Zeile kann hinzugefügt werden';

  @override
  String get adUnavailable => 'Werbung nicht verfügbar — versuchen Sie es später erneut';

  @override
  String get premiumTapHint => 'Premium — antippen';

  @override
  String get monthViewLimitedMessage => 'Die Monatsansicht ist nach einer kurzen Werbung oder mit einem Premium-Abo verfügbar.';

  @override
  String get trialEndingSoonTitle => 'Der Testzeitraum endet bald';

  @override
  String trialEndingSoonBody(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days Tagen',
      one: '$days Tag',
    );
    return 'Der Testzeitraum endet in $_temp0. Holen Sie sich jetzt Premium — danach ändert sich nichts.';
  }
}
