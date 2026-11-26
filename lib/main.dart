import 'package:flutter/material.dart';
import 'custom_calendar.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import '/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/date_symbol_data_local.dart';
import '/services/currency_service.dart';
import 'package:flutter/services.dart';
import '../widget/greeting_widget.dart';
import '/models/work_item.dart';
import '/storage/json_file_storage.dart';
import '/widget/sun_clock_widget.dart';
import '/ad_service.dart';
import '/premium_service.dart';
import '/premium_screen.dart';

// Константы для языков
const List<String> kLanguageCodes = ['ru', 'en', 'de'];

String _getLanguageName(BuildContext context, String code) {
  final l10n = AppLocalizations.of(context);
  switch (code) {
    case 'ru':
      return l10n!.languageRu;
    case 'en':
      return l10n!.languageEn;
    case 'de':
      return l10n!.languageDe;
    default:
      return code;
  }
}

// Константы для валют
const List<Map<String, String>> kCurrencies = [
  {'code': 'RUB', 'symbol': '₽'},
  {'code': 'USD', 'symbol': '\$'},
  {'code': 'EUR', 'symbol': '€'},
];

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('ru', null);
  await initializeDateFormatting('en', null);
  await initializeDateFormatting('de', null);

  // ✅ Фиксируем старт пробного периода при первом запуске
  await PremiumService.trialEnd();

  // ✅ Кэш курсов готов до первого рендера — конвертация всегда синхронная
  await CachedRates.ensureLoaded();

  // ✅ Загружаем рекламу заранее, чтобы rewarded был готов к первому тапу
  await AdService.init();

  FlutterError.onError = (details) {
    FlutterError.presentError(details);
  };

  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  ThemeMode _themeMode = ThemeMode.system;
  Color? _customThemeColor;

  Locale? _currentLocale;

  String _selectedCurrencyCode = 'RUB';

  bool _isAlarmEnabled = false;

  // Поле _prefs больше не нужно — удаляем его,
  // все обращения идут через _prefsReady()
  Future<SharedPreferences>? _prefsFuture;

  List<WorkItem> _currentMonthWorks = [];

  /// Единая точка доступа к SharedPreferences: кэширует сам Future,
  /// поэтому любые одновременные вызовы получат один экземпляр.
  Future<SharedPreferences> _prefsReady() =>
      _prefsFuture ??= SharedPreferences.getInstance();

  @override
  void initState() {
    super.initState();
    _loadAppSettings();
    _loadMonthWorks();
  }

  Future<void> _loadMonthWorks() async {
    final now = DateTime.now();
    final firstDay = DateTime(now.year, now.month, 1);
    final lastDay = DateTime(now.year, now.month + 1, 0);

    final works = await JsonFileStorage.instance.getWorksForPeriod(
      firstDay,
      lastDay,
    );

    if (mounted) {
      setState(() {
        _currentMonthWorks = works;
      });
    }
  }

  // НОВОЕ: конвертация суммы из WorkItem в валюту отображения
  // itemRateToRub — курс валюты итема к рублю (сохранён в WorkItem.exchangeRateToRub)
  // displayCurrency — валюта отображения (например, USD)

  Brightness _getBrightnessForColor(Color color) {
    final double luminance =
        // ignore: deprecated_member_use
        (0.299 * color.red + 0.587 * color.green + 0.114 * color.blue) / 255;
    return luminance > 0.5 ? Brightness.light : Brightness.dark;
  }

  Color _getPopupMenuBackgroundColor(Color baseColor) {
    final double luminance =
        // ignore: deprecated_member_use
        0.299 * baseColor.red +
        // ignore: deprecated_member_use
        0.587 * baseColor.green +
        // ignore: deprecated_member_use
        0.114 * baseColor.blue;

    if (luminance > 186) {
      // Для светлых тем — затемняем на 10 %
      return Color.fromRGBO(
        // ignore: deprecated_member_use
        (baseColor.red * 0.9).round(),
        // ignore: deprecated_member_use
        (baseColor.green * 0.9).round(),
        // ignore: deprecated_member_use
        (baseColor.blue * 0.9).round(),
        1.0,
      );
    } else {
      // Для тёмных тем — осветляем на 15 %
      return Color.fromRGBO(
        // ignore: deprecated_member_use
        baseColor.red + ((255 - baseColor.red) * 0.15).round(),
        // ignore: deprecated_member_use
        baseColor.green + ((255 - baseColor.green) * 0.15).round(),
        // ignore: deprecated_member_use
        baseColor.blue + ((255 - baseColor.blue) * 0.15).round(),
        1.0,
      );
    }
  }

  String getCurrencySymbol(String code) {
    return kCurrencies.firstWhere(
      (c) => c['code'] == code,
      orElse: () => {'symbol': '?'},
    )['symbol']!;
  }

  Future<void> _loadAppSettings() async {
    final prefs = await _prefsReady();

    const List<String> supportedCodes = ['ru', 'en', 'de'];

    // 1. Локаль: сохранённая → системная (если поддерживается) → 'en'
    final savedLocale = prefs.getString('locale');
    String localeCode;
    if (savedLocale != null && supportedCodes.contains(savedLocale)) {
      localeCode = savedLocale;
    } else {
      final systemCode =
          WidgetsBinding.instance.platformDispatcher.locale.languageCode;
      localeCode = supportedCodes.contains(systemCode) ? systemCode : 'en';
    }

    // 2. Валюта: сохранённая → по локали (ru → RUB, de → EUR, иначе → USD)
    final savedCurrency = prefs.getString('currency_code');
    String currencyCode;
    if (savedCurrency != null) {
      currencyCode = savedCurrency;
    } else {
      currencyCode = switch (localeCode) {
        'ru' => 'RUB',
        'de' => 'EUR',
        _ => 'USD',
      };
    }

    // 3. Тема
    final savedTheme = prefs.getString('theme_mode');
    final themeMode = savedTheme != null
        ? ThemeMode.values.asNameMap()[savedTheme] ?? ThemeMode.system
        : _themeMode;

    // 4. Кастомный цвет
    final colorValue = prefs.getInt('custom_theme_color');
    final customColor = colorValue != null
        ? Color(colorValue)
        : _customThemeColor;

    // 5. Будильник
    final alarm = prefs.getBool('is_alarm_enabled') ?? false;

    if (mounted) {
      setState(() {
        _currentLocale = Locale(localeCode);
        _selectedCurrencyCode = currencyCode;
        _themeMode = themeMode;
        _customThemeColor = customColor;
        _isAlarmEnabled = alarm;
      });
    }
  }

  // Метод для обновления валюты
  double getCurrentRate(String currencyCode) {
    if (currencyCode == 'RUB') return 1.0;
    final rates =
        CachedRates.forDate(DateTime.now()) ?? CachedRates.latestRates();
    return rates?[currencyCode] ??
        0.0; // 0 = курса нет, вызывающий код решает сам
  }

  double convertAmount(double amount, String fromCurrency, String toCurrency) {
    if (fromCurrency == toCurrency) return amount;

    // RUB = базовая валюта, курс = 1.0 всегда
    final rates =
        CachedRates.forDate(DateTime.now()) ?? CachedRates.latestRates();

    final double fromRate;
    final double toRate;

    if (fromCurrency == 'RUB') {
      fromRate = 1.0;
    } else {
      fromRate = rates?[fromCurrency] ?? 0.0;
    }
    if (toCurrency == 'RUB') {
      toRate = 1.0;
    } else {
      toRate = rates?[toCurrency] ?? 0.0;
    }

    if (fromRate <= 0 || toRate <= 0) return amount;

    return amount * (fromRate / toRate);
  }

  double convertFromItem(
    double amount,
    double itemRateToRub,
    String displayCurrency,
    DateTime date,
  ) {
    final amountInRub = amount * itemRateToRub;
    if (displayCurrency == 'RUB') return amountInRub;

    final rates = CachedRates.forDate(date) ?? CachedRates.latestRates();
    final displayRateToRub = rates?[displayCurrency];
    if (displayRateToRub == null || displayRateToRub <= 0) {
      return amountInRub; // кэша нет вообще (свежая установка) — рубли
    }
    return amountInRub / displayRateToRub;
  }

  Future<void> _updateCurrency(String currencyCode) async {
    final prefs = await _prefsReady();

    await prefs.setString('currency_code', currencyCode);
    if (mounted) {
      setState(() {
        _selectedCurrencyCode = currencyCode;
      });
    }
  }

  void _updateTheme(ThemeMode newTheme) {
    setState(() {
      _themeMode = newTheme;
      _customThemeColor = null;
    });
    _prefsReady().then((prefs) {
      prefs.setString('theme_mode', newTheme.name);
      prefs.remove('custom_theme_color');
    });
  }

  Future<void> _updateCustomColor(Color newColor) async {
    final prefs = await _prefsReady();

    await prefs.setInt('custom_theme_color', newColor.toARGB32());
    if (mounted) {
      setState(() {
        _customThemeColor = newColor;
      });
    }
  }

  ThemeData _buildTheme() {
    if (_customThemeColor != null) {
      final Color primaryColor = _customThemeColor!;
      final Color backgroundColor = primaryColor;
      final Color appBarBackgroundColor = primaryColor;
      final Color foregroundColor = _getContrastColor(primaryColor);
      final Color surfaceColor = primaryColor;

      return ThemeData(
        brightness: _getBrightnessForColor(primaryColor),
        primaryColor: primaryColor,
        primarySwatch: _createMaterialColor(primaryColor),
        scaffoldBackgroundColor: backgroundColor,

        inputDecorationTheme: InputDecorationTheme(
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8.0),
            borderSide: BorderSide(color: primaryColor, width: 2.0),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8.0),
            borderSide: BorderSide(
              color: foregroundColor.withValues(alpha: 0.4),
              width: 1.5,
            ),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8.0),
            borderSide: BorderSide(color: Colors.red, width: 2.0),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8.0),
            borderSide: BorderSide(color: Colors.red[700]!, width: 2.0),
          ),
          fillColor: surfaceColor,
          filled: true,
          hintStyle: TextStyle(
            color: foregroundColor.withValues(alpha: 0.6),
            fontSize: 14.0,
          ),
        ),

        textSelectionTheme: TextSelectionThemeData(
          cursorColor: foregroundColor,
          selectionColor: foregroundColor.withValues(alpha: 0.3),
          selectionHandleColor: foregroundColor,
        ),

        appBarTheme: AppBarTheme(
          backgroundColor: appBarBackgroundColor,
          foregroundColor: foregroundColor,
          elevation: 0,
        ),

        colorScheme: ColorScheme(
          brightness: _getBrightnessForColor(primaryColor),
          primary: primaryColor,
          onPrimary: foregroundColor,
          secondary: primaryColor.withValues(alpha: 0.8),
          onSecondary: foregroundColor,
          error: Colors.red,
          onError: Colors.white,
          surface: surfaceColor,
          onSurface: foregroundColor,
        ),

        popupMenuTheme: PopupMenuThemeData(
          color: _getPopupMenuBackgroundColor(primaryColor),
        ),

        cardTheme: CardThemeData(
          color: primaryColor,
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),

        // ИСПРАВЛЕНО: используем явные цвета, а не Theme.of(context)
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: foregroundColor,
            foregroundColor: primaryColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),

        // ИСПРАВЛЕНО: контрастный цвет вместо primaryColor
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(foregroundColor: foregroundColor),
        ),

        // НОВОЕ: чтобы TimePicker был читаемым
        timePickerTheme: TimePickerThemeData(
          backgroundColor: primaryColor, // Фон всего пикера (твой фиолетовый)
          dialTextColor:
              foregroundColor, // Цвет цифр на циферблате (1, 2, 3...)
          hourMinuteTextColor:
              foregroundColor, // Цвет крупных цифр слева (8:00)
          dayPeriodTextColor: foregroundColor, // Цвет AM/PM
          entryModeIconColor: foregroundColor, // Цвет иконки переключения
          // Стили рамок (чтобы отделить блоки друг от друга)
          dayPeriodShape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: BorderSide(color: foregroundColor.withValues(alpha: 0.4)),
          ),
          hourMinuteShape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: BorderSide(color: foregroundColor.withValues(alpha: 0.4)),
          ),
        ),

        fontFamily: 'Roboto',
        dividerColor: primaryColor.withValues(alpha: 0.2),
        hintColor: foregroundColor.withValues(alpha: 0.6),
        tabBarTheme: TabBarThemeData(indicatorColor: primaryColor),
        dialogTheme: DialogThemeData(backgroundColor: backgroundColor),
      );
    }

    switch (_themeMode) {
      case ThemeMode.dark:
        return ThemeData(
          brightness: Brightness.dark,
          scaffoldBackgroundColor: Colors.grey[900]!,
          appBarTheme: AppBarTheme(backgroundColor: Colors.grey[800]),
          colorScheme: ColorScheme.dark().copyWith(
            surface: Colors.grey[900]!,
            onSurface: Colors.white,
          ),
          fontFamily: 'Roboto',
          popupMenuTheme: PopupMenuThemeData(color: Colors.grey[800]!),
        );
      case ThemeMode.light:
      case ThemeMode.system:
        final Color lightSurfaceColor = _calculateSurfaceColor(Colors.white);
        return ThemeData(
          primarySwatch: Colors.blue,
          scaffoldBackgroundColor: Colors.white,
          appBarTheme: const AppBarTheme(foregroundColor: Colors.black),
          colorScheme: ColorScheme.light().copyWith(
            surface: lightSurfaceColor,
            onSurface: Colors.black,
          ),
          fontFamily: 'Roboto',
          popupMenuTheme: PopupMenuThemeData(color: Colors.grey[100]!),
        );
    }
  }

  MaterialColor _createMaterialColor(Color color) {
    List<double> strengths = <double>[
      .05,
      .1,
      .2,
      .3,
      .4,
      .5,
      .6,
      .7,
      .8,
      .9,
      1.0,
    ];
    Map<int, Color> swatch = {};
    // ignore: deprecated_member_use
    final int r = color.red, g = color.green, b = color.blue;

    for (var strength in strengths) {
      final double ds = 0.5 - strength;
      swatch[(strength * 1000).toInt()] = Color.fromRGBO(
        ds > 0 ? r + ((255 - r) * ds).round() : r + (r * ds).round(),
        ds > 0 ? g + ((255 - g) * ds).round() : g + (g * ds).round(),
        ds > 0 ? b + ((255 - b) * ds).round() : b + (b * ds).round(),
        1,
      );
    }
    // ignore: deprecated_member_use
    return MaterialColor(color.value, swatch);
  }

  Future<void> _updateLocale(String localeCode) async {
    final prefs = await _prefsReady();

    await prefs.setString('locale', localeCode);
    if (mounted) {
      setState(() {
        _currentLocale = Locale(localeCode);
      });
    }
  }

  Future<void> _toggleAlarm(bool value) async {
    final prefs = await _prefsReady();

    await prefs.setBool('is_alarm_enabled', value);
    if (mounted) {
      setState(() {
        _isAlarmEnabled = value;
      });
    }
  }

  Color _getContrastColor(Color color) {
    final luminance =
        // ignore: deprecated_member_use
        0.299 * color.red + 0.587 * color.green + 0.114 * color.blue;
    return luminance > 186 ? Colors.black : Colors.white;
  }

  Color _calculateSurfaceColor(Color baseColor) {
    // ignore: deprecated_member_use
    return Color.alphaBlend(baseColor.withOpacity(0.1), Colors.white);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      // onGenerateTitle вызывается с контекстом, где локализация уже доступна
      onGenerateTitle: (context) =>
          AppLocalizations.of(context)?.appTitle ?? 'Work Cal',
      theme: _buildTheme(),
      themeMode: _themeMode,
      debugShowCheckedModeBanner: false,
      locale: _currentLocale,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: MyHomePage(
        onThemeChanged: _updateTheme,
        onCustomColorChanged: _updateCustomColor,
        customThemeColor: _customThemeColor,
        onLocaleChanged: _updateLocale,
        selectedCurrencyCode: _selectedCurrencyCode,
        currencySymbol: getCurrencySymbol(_selectedCurrencyCode),
        currentMonthWorks: _currentMonthWorks,
        getCurrentRate: getCurrentRate, // тот же метод
        isAlarmEnabled: _isAlarmEnabled,
        onAlarmToggled: _toggleAlarm,
        convertFromItem: convertFromItem, // тот же метод
        convertAmount: convertAmount, // новый параметр
      ),
    );
  }
}

class MyHomePage extends StatefulWidget {
  final Function(ThemeMode) onThemeChanged;
  final Function(Color) onCustomColorChanged;
  final Color? customThemeColor;
  final Function(String) onLocaleChanged;
  final String selectedCurrencyCode;
  final String currencySymbol;
  final List<WorkItem> currentMonthWorks;
  final double Function(String) getCurrentRate; // используем это везде
  final bool isAlarmEnabled;
  final Function(bool) onAlarmToggled;
  final double Function(double, double, String, DateTime)
  convertFromItem; // используем это везде

  // Единственное новое поле
  final double Function(double, String, String) convertAmount;

  const MyHomePage({
    super.key,
    required this.onThemeChanged,
    required this.onCustomColorChanged,
    this.customThemeColor,
    required this.onLocaleChanged,
    required this.selectedCurrencyCode,
    required this.currencySymbol,
    required this.currentMonthWorks,
    required this.getCurrentRate,
    required this.isAlarmEnabled,
    required this.onAlarmToggled,
    required this.convertFromItem,
    required this.convertAmount, // передаём явно
  });

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  bool _isPremium = false;

  @override
  void initState() {
    super.initState();
    _loadPremiumStatus();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _maybeShowTrialReminder();
    });
  }

  void _handleDateInteraction(DateTime date, bool isDoubleClick) {}

  Future<void> _loadPremiumStatus() async {
    final premium = await PremiumService.isPremium();
    if (mounted) {
      setState(() {
        _isPremium = premium;
      });
    }
  }

  Future<void> _maybeShowTrialReminder() async {
    final daysLeft = await PremiumService.shouldRemindTrial();
    if (daysLeft == null || !mounted) return;

    final l10n = AppLocalizations.of(context)!;
    await PremiumService.markReminderShown();
    if (!mounted) return;

    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.trialEndingSoonTitle),
        content: Text(l10n.trialEndingSoonBody(daysLeft)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(l10n.close),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const PremiumScreen()),
              );
            },
            child: Text(l10n.payButton),
          ),
        ],
      ),
    );
  }

  void _showCurrencySelection(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppLocalizations.of(context)!.selectCurrency),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: kCurrencies.length,
            itemBuilder: (context, index) {
              final currency = kCurrencies[index];
              final code = currency['code']!;
              return ListTile(
                leading: Text(currency['symbol']!),
                title: Text(_getCurrencyName(context, code)),
                subtitle: Text(code),
                onTap: () {
                  Navigator.of(context).pop();
                  _updateCurrency(code);
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              AppLocalizations.of(context)!.cancel,
              style: TextStyle(
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.white
                    : Colors.black,
                fontSize: 16,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _getCurrencyName(BuildContext context, String code) {
    final l10n = AppLocalizations.of(context);
    switch (code) {
      case 'RUB':
        return l10n!.currencyRUB;
      case 'USD':
        return l10n!.currencyUSD;
      case 'EUR':
        return l10n!.currencyEUR;
      default:
        return code;
    }
  }

  Future<void> _updateCurrency(String currencyCode) async {
    final _MyAppState? appState = context
        .findAncestorStateOfType<_MyAppState>();
    if (appState != null) {
      await appState._updateCurrency(currencyCode);
    }
  }

  void _showColorPicker(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    double dialogWidth = 380.0;
    double dialogHeight = screenHeight * 0.7;

    // Локальное состояние для выбранного цвета внутри диалога
    Color currentColor = widget.customThemeColor ?? Colors.blue;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(AppLocalizations.of(context)!.customTheme),
          content: SizedBox(
            width: dialogWidth,
            height: dialogHeight,
            child: SingleChildScrollView(
              child: Column(
                children: [
                  ColorPicker(
                    pickerColor: currentColor,
                    onColorChanged: (Color color) {
                      setState(() {
                        currentColor = color;
                      });
                    },
                    colorPickerWidth: dialogWidth - 40,
                    pickerAreaHeightPercent: 0.6,
                    enableAlpha: false,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                AppLocalizations.of(context)!.cancel,
                style: TextStyle(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? Colors.white
                      : Colors.black,
                  fontSize: 16,
                ),
              ),
            ),
            TextButton(
              onPressed: () {
                widget.onCustomColorChanged(currentColor);
                Navigator.of(context).pop();
              },
              child: Text(
                AppLocalizations.of(context)?.apply ?? 'Apply',
                style: TextStyle(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? Colors.white
                      : Colors.black,
                  fontSize: 16,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showlanguage(BuildContext context, Function(String) onLocaleChanged) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppLocalizations.of(context)!.language),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: kLanguageCodes.length,
            itemBuilder: (context, index) {
              final code = kLanguageCodes[index];
              return ListTile(
                leading: Text(code),
                title: Text(_getLanguageName(context, code)),
                onTap: () async {
                  Navigator.of(context).pop();
                  await onLocaleChanged(code);
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              AppLocalizations.of(context)!.cancel,
              style: TextStyle(
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.white
                    : Colors.black,
                fontSize: 16,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    // Адаптивная ширина шапки: максимум 380 px, минимум 200 px
    final calendarWidth = (width * 0.95).clamp(200.0, 380.0);

    // Логотип = 30% ширины шапки (как в твоей версии)
    final double logoHeight = calendarWidth * 0.25;

    // Высота тулбара динамическая (подстраивается под логотип)
    final double toolbarHeight = logoHeight + 1.0;

    final padding = width * 0.04;
    final scaffoldBackgroundColor = Theme.of(context).scaffoldBackgroundColor;

    // Вычисляем яркость фона для выбора цвета текста
    final luminance = scaffoldBackgroundColor.computeLuminance();
    final greetingColor = luminance > 0.5 ? Colors.black : Colors.white;

    // Цвета для SunClockWidget — адаптируются под тему
    final circleColor = luminance > 0.5
        ? const Color(0xFF000000) // светлая тема — чёрный круг
        : const Color(0xFFFFFFFF); // тёмная тема — белый круг

    final sunColor = const Color.fromARGB(
      255,
      255,
      230,
      70,
    ); // жёлтый в обеих темах

    return Scaffold(
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(toolbarHeight),
        child: SafeArea(
          top: true,
          child: Container(
            width: calendarWidth,
            alignment: Alignment.center,
            child: SizedBox(
              width: calendarWidth,
              child: Stack(
                children: [
                  // Фоновый AppBar (подложка, цвет, статус-бар)
                  AppBar(
                    title: const Text(''),
                    elevation: 0,
                    backgroundColor: scaffoldBackgroundColor,
                    actions: const [SizedBox()],
                    systemOverlayStyle: SystemUiOverlayStyle(
                      statusBarColor: scaffoldBackgroundColor,
                      statusBarIconBrightness: luminance > 0.5
                          ? Brightness.dark
                          : Brightness.light,
                    ),
                  ),

                  // SunClockWidget по центру вместо статичного логотипа
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Center(
                      child: SunClockWidget(
                        size: logoHeight,
                        circleColor: circleColor,
                        sunColor: sunColor,
                      ),
                    ),
                  ),

                  // Меню «три точки» справа
                  Positioned(
                    right: calendarWidth * 0.03,
                    top: toolbarHeight / 2 - 12,
                    child: PopupMenuButton<dynamic>(
                      icon: const Icon(Icons.more_vert),
                      itemBuilder: (BuildContext context) => [
                        PopupMenuItem<ThemeMode>(
                          value: ThemeMode.light,
                          child: Row(
                            children: [
                              const Icon(Icons.wb_sunny),
                              const SizedBox(width: 8.0),
                              Text(AppLocalizations.of(context)!.lightTheme),
                            ],
                          ),
                        ),
                        PopupMenuItem<ThemeMode>(
                          value: ThemeMode.dark,
                          child: Row(
                            children: [
                              const Icon(Icons.dark_mode),
                              const SizedBox(width: 8.0),
                              Text(AppLocalizations.of(context)!.darkTheme),
                            ],
                          ),
                        ),
                        PopupMenuItem<String>(
                          value: 'custom_color',
                          child: Row(
                            children: [
                              const Icon(Icons.palette),
                              const SizedBox(width: 8.0),
                              Text(AppLocalizations.of(context)!.customTheme),
                            ],
                          ),
                        ),
                        PopupMenuItem<String>(
                          value: 'toggle_alarm',
                          child: Row(
                            children: [
                              Icon(
                                widget.isAlarmEnabled
                                    ? Icons.alarm
                                    : Icons.alarm_off,
                                color: widget.isAlarmEnabled
                                    ? Colors.blue
                                    : Colors.grey,
                              ),
                              const SizedBox(width: 8.0),
                              Text(
                                AppLocalizations.of(context)?.alarm ?? 'Alarm',
                              ),

                              const Spacer(),
                              Checkbox(
                                value: widget.isAlarmEnabled,
                                onChanged: (_) {
                                  Navigator.pop(context, 'toggle_alarm');
                                },
                              ),
                            ],
                          ),
                        ),
                        const PopupMenuDivider(),
                        PopupMenuItem<String>(
                          value: 'language',
                          child: Row(
                            children: [
                              const Icon(Icons.language),
                              const SizedBox(width: 8.0),
                              Text(AppLocalizations.of(context)!.language),
                            ],
                          ),
                        ),

                        PopupMenuItem<String>(
                          value: 'currency',
                          child: Row(
                            children: [
                              const Icon(Icons.attach_money),
                              const SizedBox(width: 8.0),
                              Text(AppLocalizations.of(context)!.currency),
                            ],
                          ),
                        ),
                      ],
                      onSelected: (dynamic selectedValue) {
                        if (selectedValue is ThemeMode) {
                          widget.onThemeChanged(selectedValue);
                        } else if (selectedValue == 'language') {
                          _showlanguage(context, widget.onLocaleChanged);
                        } else if (selectedValue == 'currency') {
                          _showCurrencySelection(context);
                        } else if (selectedValue == 'custom_color') {
                          _showColorPicker(context);
                        } else if (selectedValue == 'toggle_alarm') {
                          // <--- НОВОЕ
                          widget.onAlarmToggled(!widget.isAlarmEnabled);
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.only(top: 2.0, left: padding, right: padding),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              GreetingWidget(
                textColor: greetingColor,
                works: widget.currentMonthWorks,
                l10n: AppLocalizations.of(context)!,
                selectedCurrencyCode: widget.selectedCurrencyCode,
                convertFromItem: widget.convertFromItem,
              ),
              const SizedBox(height: 8.0),
              Expanded(
                child: CustomCalendar(
                  onDateInteraction: _handleDateInteraction,
                  scaffoldBackgroundColor: scaffoldBackgroundColor,
                  selectedCurrencyCode: widget.selectedCurrencyCode,
                  isAlarmEnabled: widget.isAlarmEnabled,
                  onAlarmToggled: widget.onAlarmToggled,

                  // Было (с findAncestorStateOfType) — удаляем полностью
                  // convertAmount: (amount, from, to) => (context.findAncestorStateOfType<_MyAppState>()?.convertAmount(...) ?? amount),

                  // Стало (прямой колбэк)
                  convertAmount: widget.convertAmount,

                  // Было
                  // getCurrentRate: (currencyCode) => (context.findAncestorStateOfType<_MyAppState>()?.getCurrentRate(...) ?? 1.0),

                  // Стало
                  getCurrentRate: widget.getCurrentRate,

                  // Было
                  // convertFromItem: (amount, itemRateToRub, displayCurrency, date) =>
                  //   (context.findAncestorStateOfType<_MyAppState>()?.convertFromItem(...) ?? amount),

                  // Стало
                  convertFromItem: widget.convertFromItem,
                ),
              ),

              // 👇 Контейнер для рекламы (фиксированная высота 50 px)
              if (!_isPremium) ...[
                const SizedBox(height: 12), // отступ сверху
                _buildAdContainer(),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAdContainer() {
    return Container(
      height: 90,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border.all(color: Colors.grey.withValues(alpha: 0.3)),
        borderRadius: BorderRadius.circular(8),
      ),
      alignment: Alignment.center,
      child: Text(
        AppLocalizations.of(context)!.adPlaceholder,
        style: TextStyle(color: Colors.grey, fontSize: 14),
      ),
    );
  }
}
