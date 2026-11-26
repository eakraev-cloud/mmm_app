import 'package:flutter/material.dart';
import '../models/work_item.dart';
import '/storage/json_file_storage.dart';
import 'package:flutter/services.dart';
import 'dart:math' as math;
import '../Shift.dart';
import '/l10n/app_localizations.dart';
import '/schedule.dart';
import '/premium_service.dart';
import '/schedule_storage.dart';
import '/ad_service.dart';
import '/premium_screen.dart';
import 'dart:async';

typedef OnDataChangedCallback = void Function(List<WorkItem> items);

class WorkTableWidget extends StatefulWidget {
  final List<WorkItem> initialItems;
  final DateTime date;
  final OnDataChangedCallback? onDataChanged;
  final bool isEditable;
  final Map<String, Duration>? dayCardDurationInfo;
  final Map<String, double>? dayCardTariffSums;
  final Shift? shift;
  final VoidCallback? onSaveTime;
  final double exchangeRateToRub;
  final String selectedCurrencyCode;
  final double Function(double, double, String, DateTime)? convertFromItem;

  const WorkTableWidget({
    super.key,
    required this.date,
    this.initialItems = const [],
    this.onDataChanged,
    this.isEditable = true,
    this.dayCardDurationInfo,
    this.dayCardTariffSums,
    this.shift,
    this.onSaveTime,
    required this.exchangeRateToRub,
    required this.selectedCurrencyCode,
    this.convertFromItem,
  });

  @override
  State<WorkTableWidget> createState() => _WorkTableWidgetState();
}

class _WorkTableWidgetState extends State<WorkTableWidget> {
  final FocusNode _quantityFocusNode = FocusNode();
  final FocusNode _priceFocusNode = FocusNode();
  final JsonFileStorage _storage = JsonFileStorage();

  // фокус-нода поля «Наименование» строки ввода

  /// Масштаб по ширине экрана: 1.0 на 380 dp, от 0.8 (узкие) до 1.4 (планшеты)
  double _getScale(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    return (screenWidth / 380.0).clamp(0.8, 1.4);
  }

  TextStyle _cellTextStyle(BuildContext context) =>
      TextStyle(fontSize: 14 * _getScale(context));

  late WorkItem _currentWorkItem;

  late Map<String, double>? _tariffSums;

  List<WorkItem> _filteredItems = [];
  List<WorkItem> _allWorks = [];
  List<String> _autocompleteSuggestions = [];

  // Флаг, чтобы не пересоздавать список при каждом setState
  bool _suggestionsInitialized = false;

  FocusNode? _autocompleteFocusNode;
  TextEditingController? _autocompleteController;

  String? _editingRowId; // ID редактируемой строки (null — нет редактирования)
  final Map<String, _EditingRowResources> _editingRowResources =
      {}; // Хранилище ресурсов по ID работ

  late TextEditingController _inputQuantityController;
  late TextEditingController _inputPriceController;
  bool _canAddRow = true;

  @override
  void initState() {
    super.initState();
    _tariffSums = widget.dayCardTariffSums;
    _currentWorkItem = WorkItem.empty();

    _loadSavedWorks();

    _inputQuantityController = TextEditingController();
    _inputPriceController = TextEditingController();
  }

  Future<void> _loadSavedWorks() async {
    final savedWorks = await _storage.loadWorksForDate(widget.date);
    final validWorks = savedWorks.where(_isWorkValid).toList();

    // Загружаем ВСЕ работы для автоподстановки и поиска цены
    final allWorks = await _storage.loadData();

    if (!mounted) return; // виджет мог быть закрыт, пока грузились данные

    setState(() {
      if (validWorks.isEmpty) {
        _filteredItems = [
          WorkItem.empty().copyWith(
            id: 'tariff_${widget.date.toIso8601String()}',
            name: '',
            quantity: 0.0,
            price: 0.0,
            date: widget.date,
            hours: 0.0,
            nightHours: 0.0,
            overtimeHours: 0.0,
            tariffTotal: 0.0,
            tariffNight: 0.0,
            tariffOvertime: 0.0,
          ),
        ];
      } else {
        _filteredItems = validWorks;
      }

      // Сохраняем все работы, чтобы искать по ним цену
      _allWorks = allWorks;

      if (!_suggestionsInitialized) {
        final unique = <String, WorkItem>{};
        for (final w in allWorks) {
          if (w.name.isNotEmpty) {
            unique[w.name] = w;
          }
        }

        final list = unique.values.toList();
        list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        _autocompleteSuggestions = list.map((w) => w.name).toList();

        _suggestionsInitialized = true;
      }
    });

    // Пересчитываем лимит ПОСЛЕ загрузки данных — иначе
    // _checkAccess() увидит пустой список и покажет ввод, даже если лимит исчерпан
    await _checkAccess();
  }

  Future<void> _checkAccess() async {
    bool canAdd = false;

    // Премиум или пробный период: можно всё, без рекламы
    final isPremium = await PremiumService.isPremium();
    final trialActive = await PremiumService.isTrialActive();

    if (isPremium || trialActive) {
      canAdd = true;
    }

    if (mounted) setState(() => _canAddRow = canAdd);
  }

  Future<void> _showAccessDialog() async {
    final trialActive = await PremiumService.isTrialActive();
    final isPremium = await PremiumService.isPremium();

    if (isPremium || trialActive) {
      await _checkAccess();
      return;
    }

    // ignore: use_build_context_synchronously
    final l10n = AppLocalizations.of(context)!;

    final choice = await showDialog<String>(
      // ignore: use_build_context_synchronously
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.trialEnded),
        content: Text(l10n.trialEndedMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, 'ad'),
            child: Text(l10n.watchAd),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, 'premium'),
            child: Text(l10n.premiumLabel),
          ),
        ],
      ),
    );

    if (!mounted) return;

    if (choice == 'premium') {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const PremiumScreen()),
      );
      if (!mounted) return;
      await _checkAccess();
    } else if (choice == 'ad') {
      _showSnackBar(
        l10n.adLoading,
      ); // UX: пользователь видит, что что-то происходит

      final watched = await AdService.showRewardedAd();

      if (watched) {
        if (mounted) setState(() => _canAddRow = true);
        // ignore: use_build_context_synchronously
        _showSnackBar(AppLocalizations.of(context)!.accessUnlocked);
      } else {
        // ignore: use_build_context_synchronously
        _showSnackBar(AppLocalizations.of(context)!.adUnavailable);
      }
    }
  }

  void _updateSuggestions() {
    final unique = <String, WorkItem>{};
    for (final w in _filteredItems) {
      if (w.name.isNotEmpty) {
        unique[w.name] = w;
      }
    }

    final sorted = unique.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    // Добавляем новые наименования в начало, не теряя старые
    final newNames = sorted.map((w) => w.name).toSet();
    final existing = _autocompleteSuggestions
        .where((n) => !newNames.contains(n))
        .toList();
    _autocompleteSuggestions = [...sorted.map((w) => w.name), ...existing];
  }

  double? _findPriceForName(String name) {
    if (name.isEmpty) return null;

    // Сначала ищем среди всех работ (история)
    for (final work in _allWorks) {
      if (work.name == name) {
        return work.price;
      }
    }

    // Если не нашли — можно дополнительно проверить текущий день
    for (final work in _filteredItems) {
      if (work.name == name) {
        return work.price;
      }
    }

    return null;
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(
            color: Colors.black, // чёрный текст
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.white, // белый фон (не полупрозрачный)
      ),
    );
  }

  void _finishEditingAndFocusNewRow(
    int originalIndex,
    TextEditingController nameController,
  ) {
    _finishEditing(originalIndex, nameController);

    // Ставим фокус на поле ввода новой строки
    Future.delayed(Duration.zero, () {
      // ignore: use_build_context_synchronously
      FocusScope.of(context).requestFocus(_autocompleteFocusNode);
    });
  }

  bool _isWorkValid(WorkItem work) {
    if (work == _currentWorkItem) return true;

    final quantityValid = NumberUtils.isValidQuantity(work.quantity.toString());
    final priceValid = NumberUtils.isValidPrice(work.price.toString());

    final hoursValid = work.hours >= 0;
    final nightHoursValid =
        work.nightHours >= 0 && work.nightHours <= work.hours;

    return work.name.isNotEmpty &&
        quantityValid &&
        priceValid &&
        hoursValid &&
        nightHoursValid;
  }

  void _syncHoursAndTariffToAllRows() {
    final values = _getEffectiveTariffAndHoursForDay();
    final totalHours = values['totalHours'] ?? 0.0;

    // Если часов нет вообще — ничего не обновляем, оставляем нули
    if (totalHours <= 0) {
      return;
    }

    setState(() {
      for (int i = 0; i < _filteredItems.length; i++) {
        final work = _filteredItems[i];

        // Обновляем тарифные поля только если это не просто пустая заглушка
        // или если мы хотим обновлять все строки одинаково — можно убрать проверку isTariffOnly
        _filteredItems[i] = work.copyWith(
          hours: totalHours,
          nightHours: values['nightHours'] ?? 0.0,
          overtimeHours: values['overtimeHours'] ?? 0.0,
          tariffTotal: values['tariffTotal'] ?? 0.0,
          tariffNight: values['tariffNight'] ?? 0.0,
          tariffOvertime: values['tariffOvertime'] ?? 0.0,
        );
      }
    });
  }

  Map<String, dynamic> _getEffectiveTariffAndHoursForDay() {
    final durationInfo = widget.dayCardDurationInfo ?? const {};
    final tariffSums = widget.dayCardTariffSums ?? const {};

    double minutesToHours(Duration? d) => (d?.inMinutes ?? 0) / 60.0;

    return {
      'totalHours': minutesToHours(durationInfo['total']),
      'nightHours': minutesToHours(durationInfo['night']),
      'overtimeHours': minutesToHours(durationInfo['overtime']),
      'tariffTotal': (tariffSums['total'] ?? 0.0).toDouble(),
      'tariffNight': (tariffSums['night'] ?? 0.0).toDouble(),
      'tariffOvertime': (tariffSums['overtime'] ?? 0.0).toDouble(),
    };
  }

  @override
  Widget build(BuildContext context) => _buildWorksTable(context);

  double _calculateTextSize(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final screenWidth = mediaQuery.size.width;

    // База с учётом системного масштабирования текста (настройки ОС)
    double baseSize = 14.0 * mediaQuery.textScaler.scale(14.0) / 14.0;

    // Масштаб по ширине экрана относительно эталонных 380 dp
    baseSize *= screenWidth / 380.0;

    // Чуть крупнее в альбомной ориентации
    if (screenWidth > mediaQuery.size.height) {
      baseSize *= 1.1;
    }

    // 11 dp — читаемый минимум на узких экранах, 20 — потолок
    return baseSize.clamp(11.0, 20.0);
  }

  Widget _buildWorksTable(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final baseTextSize = _calculateTextSize(context);
    // Чуть компактнее для строки заголовка, чтобы на узких экранах было больше шансов влезть без скролла
    final headerFontSize = baseTextSize;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Горизонтальный скролл для строки заголовка: текст + кликабельная надпись «Сохранить»
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          // physics: const NeverScrollableScrollPhysics(), // можно раскомментировать, если скролл должен появляться только при нехватке места
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l10n.workTracking,
                style: TextStyle(
                  fontSize: headerFontSize * 1.1,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 8), // отступ между текстом и ссылкой
              GestureDetector(
                onTap: () async {
                  widget.onSaveTime?.call();
                  _syncHoursAndTariffToAllRows();
                  widget.onDataChanged?.call([..._filteredItems]);
                  await _saveAllWorks();
                  if (mounted) {
                    // ignore: use_build_context_synchronously
                    Navigator.pop(context);
                  }
                },
                child: Text(
                  l10n.save,
                  style: TextStyle(
                    fontSize: headerFontSize * 1.1,
                    fontWeight: FontWeight.bold,
                    color: Colors.blue,
                    decoration: TextDecoration.none,
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 2.0),
        // Скролл для самой таблицы (как было)
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Table(
            columnWidths: {
              0: FixedColumnWidth(180.0 * _getScale(context)), // Наименование
              1: FixedColumnWidth(80.0 * _getScale(context)), // Кол-во
              2: FixedColumnWidth(80.0 * _getScale(context)), // Цена
              3: FixedColumnWidth(100.0 * _getScale(context)), // Итого
            },
            border: TableBorder.all(color: Colors.blue, width: 0.5),
            children: _buildTableRows(context),
          ),
        ),
      ],
    );
  }

  List<TableRow> _buildTableRows(BuildContext context) {
    List<TableRow> rows = [];

    // 1. Строка заголовков
    final l10n = AppLocalizations.of(context)!;
    final headerStyle = _cellTextStyle(context).copyWith(
      fontWeight: FontWeight.bold,
      color: Theme.of(context).colorScheme.onSurface,
    );

    rows.add(
      TableRow(
        children: [
          TableCell(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                vertical: 4.0,
                horizontal: 2.0,
              ),
              child: Text(l10n.workNameColumn, style: headerStyle),
            ),
          ),
          TableCell(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                vertical: 4.0,
                horizontal: 2.0,
              ),
              child: Text(
                l10n.workQuantityColumn,
                textAlign: TextAlign.right,
                style: headerStyle,
              ),
            ),
          ),
          TableCell(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                vertical: 4.0,
                horizontal: 2.0,
              ),
              child: Text(
                l10n.workPriceColumn,
                textAlign: TextAlign.right,
                style: headerStyle,
              ),
            ),
          ),
          TableCell(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                vertical: 4.0,
                horizontal: 2.0,
              ),
              child: Text(
                l10n.workTotalColumn,
                textAlign: TextAlign.right,
                style: headerStyle,
              ),
            ),
          ),
        ],
      ),
    );

    // 2. Строка для ввода новых данных
    rows.add(_buildInputTableRow(context));

    // 3. Строки с существующими работами
    for (int i = 0; i < _filteredItems.length; i++) {
      final work = _filteredItems[i];

      // ГЛАВНОЕ: скрываем служебную тарифную строку в UI
      if (work.id.startsWith('tariff_')) {
        continue;
      }

      if (_editingRowId == work.id) {
        rows.add(_buildEditableTableRow(context, work, i));
      } else {
        // Используем rows.length + 1 для правильной нумерации (1, 2, 3...)
        // даже если внутри списка есть скрытые строки
        rows.add(_buildStaticTableRow(context, work, i, rows.length + 1));
      }
    }

    return rows;
  }

  TableRow _buildInputTableRow(BuildContext context) {
    final scale = _getScale(context);
    if (!widget.isEditable) {
      // Статичная затенённая строка для будущей даты (вместо полей ввода)
      return TableRow(
        children: [
          TableCell(
            child: SizedBox(
              width: 180.0 * scale,
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 2.0, horizontal: 2.0),
                child: Text(
                  '—',
                  style: TextStyle(
                    fontSize: 14 * scale,
                    color: Colors.grey[500],
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
            ),
          ),
          TableCell(
            child: Container(
              width: 80.0 * scale,
              alignment: Alignment.centerRight,
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 2.0, horizontal: 2.0),
                child: Text(
                  '—',
                  style: TextStyle(
                    fontSize: 14 * scale,
                    color: Colors.grey[500],
                  ),
                ),
              ),
            ),
          ),
          TableCell(
            child: Container(
              width: 80.0 * scale,
              alignment: Alignment.centerRight,
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 2.0, horizontal: 2.0),
                child: Text(
                  '—',
                  style: TextStyle(
                    fontSize: 14 * scale,
                    color: Colors.grey[500],
                  ),
                ),
              ),
            ),
          ),
          TableCell(
            child: Container(
              width: 100.0 * scale,
              alignment: Alignment.centerRight,
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 2.0, horizontal: 2.0),
                child: Text(
                  // ✅ КОНВЕРТАЦИЯ: общая сумма всех работ в валюте отображения
                  _formatConverted(_calculateTotalSum()),
                  style: TextStyle(
                    fontSize: 14 * scale,
                    color: Colors.grey[500],
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    }

    // Оригинальный код для редактируемого режима
    return TableRow(
      children: [
        // Колонка «Наименование» (TextField с валидацией)
        TableCell(
          child: SizedBox(
            width: 180.0,
            child: !_canAddRow
                ? GestureDetector(
                    onTap: _showAccessDialog,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4.0),
                      child: Row(
                        children: [
                          Icon(
                            Icons.lock_outline,
                            size: 16 * _getScale(context),
                            color: Colors.blue,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              AppLocalizations.of(context)!.premiumTapHint,
                              maxLines: 2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : Autocomplete<String>(
                    optionsBuilder: (TextEditingValue textEditingValue) {
                      if (textEditingValue.text.isEmpty) {
                        return const Iterable<String>.empty();
                      }
                      final lowercaseText = textEditingValue.text.toLowerCase();
                      return _autocompleteSuggestions
                          .where(
                            (option) =>
                                option.toLowerCase().contains(lowercaseText),
                          )
                          .toList();
                    },
                    onSelected: (String selected) {
                      // Ищем цену по всем работам (включая историю)
                      final price = _findPriceForName(selected);

                      if (price != null) {
                        setState(() {
                          // Подставляем цену с двумя знаками после запятой
                          _inputPriceController.text = price.toStringAsFixed(2);
                        });
                      } else {
                        // Если цена не найдена — показываем локализованное сообщение
                        _showSnackBar(
                          AppLocalizations.of(context)!.priceNotFound,
                        );
                      }

                      // Переводим фокус на «Кол-во»
                      Future.delayed(Duration.zero, () {
                        if (mounted) {
                          _quantityFocusNode.requestFocus();
                        }
                      });
                    },
                    fieldViewBuilder:
                        (
                          BuildContext context,
                          TextEditingController controller,
                          FocusNode focusNode,
                          VoidCallback onFieldSubmitted,
                        ) {
                          // Сохраняем ссылки (обязательно для работы автосохранения и фокуса)
                          _autocompleteController = controller;
                          _autocompleteFocusNode = focusNode;

                          return TextField(
                            controller: controller,
                            focusNode: focusNode,
                            enabled: widget.isEditable,
                            autofocus: false,
                            style: _cellTextStyle(context),
                            decoration: InputDecoration(
                              hintText: widget.isEditable
                                  ? AppLocalizations.of(context)!.enterWorkName
                                  : null,
                              hintStyle: TextStyle(
                                color: Colors.red,
                                fontSize: 14 * _getScale(context),
                              ),
                              border: InputBorder.none,
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 2.0,
                                vertical: 0.0,
                              ),
                            ),
                            inputFormatters: [
                              LengthLimitingTextInputFormatter(220),
                            ],
                            onSubmitted: (_) {
                              if (mounted) {
                                FocusScope.of(
                                  context,
                                ).requestFocus(_quantityFocusNode);
                              }
                            },
                          );
                        },
                  ),
          ),
        ),

        // Колонка «Кол‑во»
        TableCell(
          child: Container(
            width: 80.0,
            alignment: Alignment.centerRight,
            child: TextField(
              controller: _inputQuantityController,
              onChanged: (_) {
                // Пересчитываем предпросмотр итога без полного setState
                setState(() {});
              },
              focusNode: _quantityFocusNode,
              keyboardType: TextInputType.number,
              enabled: widget.isEditable,
              inputFormatters: [
                DecimalInputFormatter(maxDigitsBefore: 4, maxDigitsAfter: 2),
              ],
              style: _cellTextStyle(
                context,
              ).copyWith(color: widget.isEditable ? null : Colors.grey[500]),
              decoration: InputDecoration(
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 2.0,
                  vertical: 0.0,
                ),
                errorText: widget.isEditable
                    ? _validateQuantity(_inputQuantityController.text)
                    : null,
              ),
              textAlign: TextAlign.right,
              // ВАЖНО: НЕ сохраняем здесь — просто передаём фокус на Цену
              onSubmitted: (_) =>
                  FocusScope.of(context).requestFocus(_priceFocusNode),
            ),
          ),
        ),

        // Колонка «Цена»
        TableCell(
          child: Container(
            width: 80.0,
            alignment: Alignment.centerRight,
            child: TextField(
              controller: _inputPriceController,
              onChanged: (_) {
                setState(() {});
              },
              focusNode: _priceFocusNode,
              keyboardType: TextInputType.numberWithOptions(decimal: true),
              enabled: widget.isEditable,
              inputFormatters: [
                DecimalInputFormatter(maxDigitsBefore: 7, maxDigitsAfter: 2),
              ],
              style: _cellTextStyle(
                context,
              ).copyWith(color: widget.isEditable ? null : Colors.grey[500]),
              decoration: InputDecoration(
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 2.0,
                  vertical: 0.0,
                ),
                errorText: widget.isEditable
                    ? _validatePrice(_inputPriceController.text)
                    : null,
              ),
              textAlign: TextAlign.right,
              // Сохранение строки только здесь — после ввода Цены
              onSubmitted: (_) => _saveCurrentRow(),
            ),
          ),
        ),

        // Колонка «Итого»
        TableCell(
          child: Container(
            width: 100.0,
            alignment: Alignment.centerRight,
            child: Text(
              // ✅ КОНВЕРТАЦИЯ: предпросмотр суммы в валюте отображения
              _formatConverted(
                _calculatePreviewTotal(
                  _inputPriceController,
                  _inputQuantityController,
                ),
              ),
              style: _cellTextStyle(
                context,
              ).copyWith(color: widget.isEditable ? null : Colors.grey[500]),
            ),
          ),
        ),
      ],
    );
  }

  TableRow _buildEditableTableRow(
    BuildContext context,
    WorkItem work,
    int originalIndex,
  ) {
    if (!widget.isEditable) {
      return _buildStaticTableRow(
        context,
        work,
        originalIndex,
        originalIndex + 1,
      );
    }

    var resources = _editingRowResources[work.id];
    if (resources == null) {
      resources = _EditingRowResources(
        nameController: TextEditingController(text: work.name),
        quantityController: TextEditingController(
          text: work.quantity != 0
              ? _doubleToStringWithoutTrailingZeros(work.quantity)
              : '',
        ),
        priceController: TextEditingController(
          text: work.price != 0
              ? _doubleToStringWithoutTrailingZeros(work.price)
              : '',
        ),
        nameFocusNode: FocusNode(),
        quantityFocusNode: FocusNode(),
        priceFocusNode: FocusNode(),
        originalQuantity: work.quantity,
        originalPrice: work.price,
      );

      resources.nameFocusNode.addListener(() => _onFocusLost(work.id));
      resources.quantityFocusNode.addListener(() => _onFocusLost(work.id));
      resources.priceFocusNode.addListener(() => _onFocusLost(work.id));

      _editingRowResources[work.id] = resources;
    }

    final safeResources = resources;

    return TableRow(
      children: [
        // 1. Наименование
        TableCell(
          child: SizedBox(
            width: 180.0,
            child: TextField(
              controller: safeResources.nameController,
              focusNode: safeResources.nameFocusNode,
              style: _cellTextStyle(context),
              decoration: const InputDecoration(
                border: InputBorder.none,
                isDense: true,
              ),
              onSubmitted: (_) {
                FocusScope.of(
                  context,
                ).requestFocus(safeResources.quantityFocusNode);
              },
              inputFormatters: [LengthLimitingTextInputFormatter(220)],
            ),
          ),
        ),

        // 2. Кол-во (теперь на месте бывшей Цены)
        TableCell(
          child: Container(
            width: 80.0, // соответствует FixedColumnWidth для этой колонки
            alignment: Alignment.centerRight,
            child: TextField(
              controller: safeResources.quantityController,
              focusNode: safeResources.quantityFocusNode,
              keyboardType: TextInputType.number,
              inputFormatters: [
                DecimalInputFormatter(maxDigitsBefore: 4, maxDigitsAfter: 2),
                LengthLimitingTextInputFormatter(7),
              ],
              style: _cellTextStyle(context),
              textAlign: TextAlign.right,
              decoration: InputDecoration(
                border: InputBorder.none,
                isDense: true,
                errorText: _validateQuantity(
                  safeResources.quantityController.text,
                ),
              ),
              onSubmitted: (_) {
                FocusScope.of(
                  context,
                ).requestFocus(safeResources.priceFocusNode);
              },
            ),
          ),
        ),

        // 3. Цена (теперь на месте бывшего Кол-ва)
        TableCell(
          child: Container(
            width: 80.0, // соответствует FixedColumnWidth для этой колонки
            alignment: Alignment.centerRight,
            child: TextField(
              controller: safeResources.priceController,
              focusNode: safeResources.priceFocusNode,
              keyboardType: TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                DecimalInputFormatter(maxDigitsBefore: 7, maxDigitsAfter: 2),
                LengthLimitingTextInputFormatter(10),
              ],
              style: _cellTextStyle(context),
              textAlign: TextAlign.right,
              decoration: InputDecoration(
                border: InputBorder.none,
                isDense: true,
                errorText: _validatePrice(safeResources.priceController.text),
              ),
              onSubmitted: (_) {
                _finishEditingAndFocusNewRow(
                  originalIndex,
                  safeResources.nameController,
                );
                Future.delayed(Duration.zero, () {
                  if (mounted) {
                    // ignore: use_build_context_synchronously
                    FocusScope.of(context).requestFocus(_autocompleteFocusNode);
                  }
                });
              },
            ),
          ),
        ),

        // 4. Итого
        TableCell(
          child: Container(
            width: 100.0,
            alignment: Alignment.centerRight,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  // ✅ КОНВЕРТАЦИЯ: итог редактируемой строки в валюте отображения
                  _formatConverted(
                    _calculatePreviewTotal(
                      safeResources.priceController,
                      safeResources.quantityController,
                    ),
                  ),
                  style: _cellTextStyle(context),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  TableRow _buildStaticTableRow(
    BuildContext context,
    WorkItem work,
    int originalIndex,
    int displayIndex,
  ) {
    // Лениво получаем/создаём ресурсы для строки (контроллеры и фокус-ноды)
    var resources = _editingRowResources[work.id];
    if (resources == null && widget.isEditable) {
      resources = _EditingRowResources(
        nameController: TextEditingController(text: work.name),
        quantityController: TextEditingController(
          text: work.quantity != 0
              ? _doubleToStringWithoutTrailingZeros(work.quantity)
              : '',
        ),
        priceController: TextEditingController(
          text: work.price != 0
              ? _doubleToStringWithoutTrailingZeros(work.price)
              : '',
        ),
        nameFocusNode: FocusNode(),
        quantityFocusNode: FocusNode(),
        priceFocusNode: FocusNode(),
        originalQuantity: work.quantity,
        originalPrice: work.price,
      );

      // Подключаем слушатели — каждый к своей фокус‑ноде
      resources.nameFocusNode.addListener(() => _onFocusLost(work.id));
      resources.priceFocusNode.addListener(() => _onFocusLost(work.id));
      resources.quantityFocusNode.addListener(() => _onFocusLost(work.id));

      _editingRowResources[work.id] = resources;
    }
    final safeResources = resources;

    return TableRow(
      children: [
        // Наименование
        TableCell(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 2.0, horizontal: 2.0),
            child: TextField(
              controller: safeResources?.nameController,
              focusNode: safeResources?.nameFocusNode,
              enabled: widget.isEditable,
              style: _cellTextStyle(context),
              decoration: const InputDecoration(
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
              inputFormatters: [LengthLimitingTextInputFormatter(220)],
              onSubmitted: (_) {
                if (safeResources != null) {
                  FocusScope.of(
                    context,
                  ).requestFocus(safeResources.quantityFocusNode);
                }
              },
            ),
          ),
        ),

        // Кол-во
        TableCell(
          child: Container(
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.symmetric(vertical: 2.0, horizontal: 2.0),
            child: TextField(
              controller: safeResources?.quantityController,
              focusNode: safeResources?.quantityFocusNode,
              enabled: widget.isEditable,
              keyboardType: TextInputType.number,
              style: _cellTextStyle(context),
              textAlign: TextAlign.right,
              inputFormatters: [
                DecimalInputFormatter(maxDigitsBefore: 4, maxDigitsAfter: 2),
                LengthLimitingTextInputFormatter(7),
              ],
              decoration: InputDecoration(
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
                errorText: safeResources != null
                    ? _validateQuantity(safeResources.quantityController.text)
                    : null,
              ),
              onSubmitted: (_) {
                if (safeResources != null) {
                  FocusScope.of(
                    context,
                  ).requestFocus(safeResources.priceFocusNode);
                }
              },
            ),
          ),
        ),

        // Цена
        TableCell(
          child: Container(
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.symmetric(vertical: 2.0, horizontal: 2.0),
            child: TextField(
              controller: safeResources?.priceController,
              focusNode: safeResources?.priceFocusNode,
              enabled: widget.isEditable,
              keyboardType: TextInputType.numberWithOptions(decimal: true),
              style: _cellTextStyle(context),
              textAlign: TextAlign.right,
              inputFormatters: [
                DecimalInputFormatter(maxDigitsBefore: 7, maxDigitsAfter: 2),
                LengthLimitingTextInputFormatter(10),
              ],
              decoration: InputDecoration(
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
                errorText: safeResources != null
                    ? _validatePrice(safeResources.priceController.text)
                    : null,
              ),
              // ИСПРАВЛЕНИЕ: завершаем редактирование, а не переключаем фокус
              onSubmitted: (_) {
                _finishEditing(originalIndex, safeResources!.nameController);
              },
            ),
          ),
        ),

        // Итого
        TableCell(
          child: Container(
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.symmetric(vertical: 2.0, horizontal: 2.0),
            child: Text(
              _formatConverted(work.quantity * work.price),
              style: _cellTextStyle(context),
              textAlign: TextAlign.right,
            ),
          ),
        ),
      ],
    );
  }

  String _doubleToStringWithoutTrailingZeros(double value) {
    if (value == value.truncateToDouble()) {
      return value.toInt().toString();
    }
    return value.toString();
  }

  void _saveCurrentRow() {
    if (!widget.isEditable) return;

    // ⬅ НОВОЕ: проверка лимита перед любыми действиями
    if (!_canAddRow) {
      _showAccessDialog();
      return;
    }

    // Читаем наименование из контроллера Autocomplete
    final name = (_autocompleteController?.text ?? '').trim();

    final quantityText = _inputQuantityController.text;
    final priceText = _inputPriceController.text;

    final quantity = NumberUtils.parseNumber(quantityText) ?? 0.0;
    final price = NumberUtils.parseNumber(priceText) ?? 0.0;

    // Валидация перед созданием
    final tempWork = WorkItem(
      id: '',
      name: name,
      quantity: quantity,
      price: price,
      date: widget.date,
      createdAt: DateTime.now(),
      hours: 0.0,
      nightHours: 0.0,
      overtimeHours: 0.0,
      tariffTotal: 0.0,
      tariffNight: 0.0,
      tariffOvertime: 0.0,
    );

    if (!_isWorkValid(tempWork)) {
      _showSnackBar(AppLocalizations.of(context)!.invalidData);
      return;
    }

    // --- ЧАСЫ И СУММЫ ---
    final Map<String, Duration>? durationInfo = widget.dayCardDurationInfo;
    final double totalHours = (durationInfo?['total']?.inMinutes ?? 0) / 60.0;
    final double nightHours = (durationInfo?['night']?.inMinutes ?? 0) / 60.0;
    final double overtimeHours =
        (durationInfo?['overtime']?.inMinutes ?? 0) / 60.0;

    final tariffSums = _tariffSums ?? widget.dayCardTariffSums;
    final double tariffTotal = tariffSums?['total'] ?? 0.0;
    final double tariffNight = tariffSums?['night'] ?? 0.0;
    final double tariffOvertime = tariffSums?['overtime'] ?? 0.0;

    final newId =
        '${DateTime.now().millisecondsSinceEpoch}_${math.Random().nextInt(10000)}';

    final newWork = WorkItem(
      id: newId,
      name: name,
      quantity: quantity,
      price: price,
      date: widget.date,
      createdAt: DateTime.now(),
      hours: totalHours,
      nightHours: nightHours,
      overtimeHours: overtimeHours,
      tariffTotal: tariffTotal,
      tariffNight: tariffNight,
      tariffOvertime: tariffOvertime,
    );

    setState(() {
      _filteredItems.insert(0, newWork);
      // Очищаем через контроллер Autocomplete
      _autocompleteController?.clear();
      _inputQuantityController.clear();
      _inputPriceController.clear();

      // Обновляем автоподстановку
      _updateSuggestions();
    });

    _showSnackBar(AppLocalizations.of(context)!.workAdded);

    _saveAllWorks();

    // ⬅ Расходуем одну разблокировку (одна строка = один просмотр рекламы),
    // только потом пересчитываем доступ
    _checkAccess();

    Future.delayed(Duration.zero, () {
      if (mounted) {
        FocusScope.of(context).requestFocus(_autocompleteFocusNode!);
      }
    });
  }

  void _onFocusLost(String workId) {
    final resources = _editingRowResources[workId];
    if (resources != null) {
      // Проверяем, что все поля этой строки потеряли фокус
      if (!resources.nameFocusNode.hasFocus &&
          !resources.quantityFocusNode.hasFocus &&
          !resources.priceFocusNode.hasFocus) {
        final index = _filteredItems.indexWhere((item) => item.id == workId);
        if (index != -1) {
          final Map<String, Duration>? durationInfo =
              widget.dayCardDurationInfo;
          final Map<String, double>? tariffSums = _tariffSums;

          // 1. Подтягиваем актуальные часы и суммы (как в редактировании)
          if (durationInfo != null) {
            final double totalHours =
                (durationInfo['total']?.inMinutes ?? 0) / 60.0;
            final double nightHours =
                (durationInfo['night']?.inMinutes ?? 0) / 60.0;
            final double overtimeHours =
                (durationInfo['overtime']?.inMinutes ?? 0) / 60.0;

            final double tariffTotal = tariffSums?['total'] ?? 0.0;
            final double tariffNightSurcharge = tariffSums?['night'] ?? 0.0;
            final double tariffOvertimeSurcharge =
                tariffSums?['overtime'] ?? 0.0;

            // Обновляем WorkItem в списке
            final updatedWork = _filteredItems[index].copyWith(
              hours: totalHours,
              nightHours: nightHours,
              overtimeHours: overtimeHours,
              tariffTotal: tariffTotal,
              tariffNight: tariffNightSurcharge,
              tariffOvertime: tariffOvertimeSurcharge,
            );
            _filteredItems[index] = updatedWork;
          }

          // 2. Сохраняем изменения
          _finishEditing(index, resources.nameController);

          // 3. ПЕРЕНОСИМ ФОКУС НА ПЕРВУЮ ЯЧЕЙКУ СТРОКИ ВВОДА
          Future.delayed(Duration.zero, () {
            if (mounted) {
              FocusScope.of(context).requestFocus(_autocompleteFocusNode);
            }
          });
        }
      }
    }
  }

  String? _validatePrice(String value) {
    if (!widget.isEditable) return null; // Отключаем валидацию
    if (value.isEmpty) return null;

    final normalized = value.replaceAll(',', '.');
    NumberUtils.parseNumber(normalized);
    return null;
  }

  String? _validateQuantity(String value) {
    if (!widget.isEditable) return null; // Отключаем валидацию
    if (value.isEmpty) return null;

    final normalized = value.replaceAll(',', '.');
    NumberUtils.parseNumber(normalized);
    return null;
  }

  void _finishEditing(int originalIndex, TextEditingController nameController) {
    if (!widget.isEditable) return;

    try {
      final workToEdit = _filteredItems[originalIndex];
      final resources = _editingRowResources[workToEdit.id];

      if (resources == null) {
        return;
      }

      final Map<String, Duration> durationInfo =
          widget.dayCardDurationInfo ??
          {
            'total': Duration.zero,
            'night': Duration.zero,
            'overtime': Duration.zero,
          };

      final double totalHours = (durationInfo['total']?.inMinutes ?? 0) / 60.0;
      final double nightHours = (durationInfo['night']?.inMinutes ?? 0) / 60.0;
      final double overtimeHours =
          (durationInfo['overtime']?.inMinutes ?? 0) / 60.0;

      final price =
          NumberUtils.parseNumber(resources.priceController.text) ?? 0.0;
      final quantity =
          NumberUtils.parseNumber(resources.quantityController.text) ?? 0.0;

      final double tariffTotal = widget.dayCardTariffSums?['total'] ?? 0.0;
      final double tariffNight = widget.dayCardTariffSums?['night'] ?? 0.0;
      final double tariffOvertime =
          widget.dayCardTariffSums?['overtime'] ?? 0.0;

      final updatedWork = WorkItem(
        id: workToEdit.id,
        name: resources.nameController.text.trim(),
        quantity: quantity,
        price: price,
        date: widget.date,
        createdAt: workToEdit.createdAt,
        hours: totalHours,
        nightHours: nightHours,
        overtimeHours: overtimeHours,
        tariffTotal: tariffTotal,
        tariffNight: tariffNight,
        tariffOvertime: tariffOvertime,
      );

      setState(() {
        if (_isWorkValid(updatedWork)) {
          _filteredItems[originalIndex] = updatedWork;
        } else {
          _filteredItems.removeAt(originalIndex);
          if (_editingRowId == workToEdit.id) {
            _editingRowId = null;
          }
        }
      });

      widget.onDataChanged?.call([..._filteredItems]);

      final l10n = AppLocalizations.of(context)!;
      _showSnackBar(
        _isWorkValid(updatedWork)
            ? l10n.dataUpdated
            : l10n.rowRemovedInvalidData,
      );

      _saveAllWorks();

      _cleanupEditingResources(workToEdit.id);
      // ignore: empty_catches
    } catch (e) {}
  }

  Future<void> _saveAllWorks() async {
    await _storage.saveWorksForDate(widget.date, _filteredItems);
    scheduleVersionNotifier.value++;
  }

  @override
  void dispose() {
    _inputQuantityController.dispose();
    _inputPriceController.dispose();

    _quantityFocusNode.dispose();
    _priceFocusNode.dispose();

    for (final resources in _editingRowResources.values) {
      resources.dispose();
    }
    _editingRowResources.clear();

    super.dispose();
  }

  double _calculatePreviewTotal(
    TextEditingController quantityController,
    TextEditingController priceController,
  ) {
    try {
      final quantityText = quantityController.text.trim();
      final priceText = priceController.text.replaceAll(',', '.').trim();

      if (quantityText.isEmpty || priceText.isEmpty) {
        return _calculateTotalSum();
      }

      final quantity = double.tryParse(quantityText) ?? 0.0;
      final price = double.tryParse(priceText) ?? 0.0;

      final product = quantity * price;

      // Если произведение равно 0, возвращаем общую сумму всех строк
      if (product == 0.0) {
        return _calculateTotalSum();
      }

      return product;
    } catch (_) {
      return _calculateTotalSum();
    }
  }

  double _convert(double amountInScheduleCurrency) =>
      widget.convertFromItem != null
      ? widget.convertFromItem!(
          amountInScheduleCurrency,
          widget.exchangeRateToRub,
          widget.selectedCurrencyCode,
          widget.date, // ✅ дата карточки дня, к которой привязан виджет
        )
      : amountInScheduleCurrency;

  String _formatConverted(double amountInScheduleCurrency) {
    return '${_convert(amountInScheduleCurrency).toStringAsFixed(2)} '
        '${Schedule.getCurrencySymbol(widget.selectedCurrencyCode)}';
  }

  double _calculateTotalSum() {
    return _filteredItems
        .where(_isWorkValid)
        .map((work) => work.total)
        .fold(0.0, (sum, total) => sum + total);
  }

  void _cleanupEditingResources(String workId) {
    final resources = _editingRowResources.remove(workId);
    resources?.dispose();
  }
}

class NumberUtils {
  static double? parseNumber(String input) {
    if (input.isEmpty) return null;

    // Заменяем запятые на точки
    final normalized = input.replaceAll(',', '.');

    // Проверяем формат: цифры + опциональная точка + цифры
    if (!RegExp(r'^\d*\.?\d*$').hasMatch(normalized)) {
      return null;
    }

    // Блокируем случаи с точкой в начале/конце без цифр
    if (normalized.startsWith('.') || normalized.endsWith('.')) {
      return null;
    }

    return double.tryParse(normalized);
  }

  static bool isValidPrice(String input) {
    final number = parseNumber(input);
    if (number == null) return false;
    return number >= 0.01 && number <= 9999999.99;
  }

  static bool isValidQuantity(String input) {
    final number = parseNumber(input);
    if (number == null) return false;
    return number >= 0.01 && number <= 9999.99;
  }

  static String formatToTwoDecimals(double number) {
    return number.toStringAsFixed(2);
  }
}

class DecimalInputFormatter extends TextInputFormatter {
  final int maxDigitsBefore;
  final int maxDigitsAfter;

  DecimalInputFormatter({
    required this.maxDigitsBefore,
    required this.maxDigitsAfter,
  });

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    String newText = newValue.text;

    // Пустая строка — разрешаем (пользователь стёр всё)
    if (newText.isEmpty) return newValue;

    // Заменяем запятые на точки
    newText = newText.replaceAll(',', '.');

    // Считаем количество точек: если больше одной — запрещаем
    int dotCount = newText.split('.').length - 1;
    if (dotCount > 1) return oldValue;

    List<String> parts = newText.split('.');
    String integerPart = parts[0];
    String? fractionalPart = parts.length > 1 ? parts[1] : null;

    // --- ГЛАВНОЕ ИСПРАВЛЕНИЕ: обработка .5 → 0.5 ---
    if (integerPart.isEmpty &&
        fractionalPart != null &&
        fractionalPart.isNotEmpty) {
      integerPart = '0';
      // ВАЖНО: сразу обновляем newText, чтобы валидатор видел "0.5", а не ".5"
      newText = fractionalPart.isEmpty
          ? integerPart
          : '$integerPart.$fractionalPart';
    }

    // Ограничение длины целой части
    if (integerPart.length > maxDigitsBefore) {
      integerPart = integerPart.substring(0, maxDigitsBefore);
      newText = fractionalPart != null
          ? '$integerPart.$fractionalPart'
          : integerPart;
    }

    // Ограничение длины дробной части
    if (fractionalPart != null && fractionalPart.length > maxDigitsAfter) {
      fractionalPart = fractionalPart.substring(0, maxDigitsAfter);
      newText = '$integerPart.$fractionalPart';
    }

    // Валидация: теперь newText уже содержит "0.5" вместо ".5", поэтому пройдёт
    if (!RegExp(r'^\d*\.?\d*$').hasMatch(newText)) {
      return oldValue;
    }

    return newValue.copyWith(text: newText);
  }
}

// Класс для хранения ресурсов одной редактируемой строки
class _EditingRowResources {
  final TextEditingController nameController;
  final TextEditingController priceController;
  final TextEditingController quantityController;
  final FocusNode nameFocusNode;
  final FocusNode quantityFocusNode;
  final FocusNode priceFocusNode;
  final double originalQuantity;
  final double originalPrice;

  _EditingRowResources({
    required this.nameController,
    required this.quantityController,
    required this.priceController,
    required this.nameFocusNode,
    required this.quantityFocusNode,
    required this.priceFocusNode,
    required this.originalQuantity,
    required this.originalPrice,
  });

  void dispose() {
    nameController.dispose();
    quantityController.dispose();
    priceController.dispose();
    nameFocusNode.dispose();
    quantityFocusNode.dispose();
    priceFocusNode.dispose();
  }
}
