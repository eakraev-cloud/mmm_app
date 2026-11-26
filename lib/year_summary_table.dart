// year_summary_table.dart
import 'package:flutter/material.dart';
import 'package:mmm_app/models/work_item.dart';
import 'package:mmm_app/storage/json_file_storage.dart';
import 'package:intl/intl.dart';
import 'package:mmm_app/schedule.dart';
import 'package:mmm_app/l10n/app_localizations.dart';

class YearSummaryTable extends StatefulWidget {
  final int year;

  // ✅ ДОБАВЛЕНО: валюта отображения и конвертация
  final double exchangeRateToRub;
  final String selectedCurrencyCode;
  final double Function(double, double, String, DateTime)? convertFromItem;

  const YearSummaryTable({
    super.key,
    required this.year,
    required this.exchangeRateToRub,
    required this.selectedCurrencyCode,
    this.convertFromItem,
  });

  @override
  State<YearSummaryTable> createState() => _YearSummaryTableState();
}

class _YearSummaryTableState extends State<YearSummaryTable> {
  late Future<List<Map<String, dynamic>>> _summaryDataFuture;

  // Фиксированные ширины колонок (в dp)
  static const double colMonth = 90.0;
  static const double colAmount = 190.0;
  static const double colHours = 220.0;
  static const double colTariff = 250.0;

  @override
  void initState() {
    super.initState();
    _summaryDataFuture = _loadYearSummaryData(widget.year);
  }

  // Формат валюты с динамической локалью (без хардкода ru_RU)
  NumberFormat _getCurrencyFormat() {
    final locale = Localizations.localeOf(context).languageCode;
    // Если язык не найден, fallback на ru_RU
    final localeStr = locale == 'en' ? 'en_US' : 'ru_RU';
    return NumberFormat('#,##0.00', localeStr);
  }

  Future<List<Map<String, dynamic>>> _loadYearSummaryData(int year) async {
    final storage = JsonFileStorage();
    final List<Map<String, dynamic>> monthlyData = [];

    // Конвертация одной записи по её дате и её курсу
    final convert = widget.convertFromItem;
    double convertItem(double amount, double rateToRub, DateTime date) =>
        convert?.call(amount, rateToRub, widget.selectedCurrencyCode, date) ??
        amount;

    for (int month = 1; month <= 12; month++) {
      final List<WorkItem> monthWorks = [];
      final lastDay = DateTime(year, month + 1, 0).day;

      for (int day = 1; day <= lastDay; day++) {
        final date = DateTime(year, month, day);
        final dayWorks = await storage.loadWorksForDate(date);
        monthWorks.addAll(dayWorks);
      }

      double amountPiecework = 0.0;
      double tariffTotal = 0.0;
      double tariffNight = 0.0;
      double tariffOvertime = 0.0;

      double totalHours = 0.0;
      double nightHours = 0.0;
      double overtimeHours = 0.0;

      DateTime? prevDate;

      for (final work in monthWorks) {
        final currentDate = DateTime(
          work.date.year,
          work.date.month,
          work.date.day,
        );

        final shouldSkipDate =
            prevDate != null &&
            currentDate.year == prevDate.year &&
            currentDate.month == prevDate.month &&
            currentDate.day == prevDate.day;

        // Сдельная сумма — каждая запись по курсу своей даты
        amountPiecework += convertItem(
          work.price * work.quantity,
          work.exchangeRateToRub,
          work.date,
        );

        // Часы и тарифы — только для первой записи каждого дня
        // (та же логика скрытия дублей дат, что и в таблицах)
        if (!shouldSkipDate) {
          totalHours += work.hours;
          nightHours += work.nightHours;
          overtimeHours += work.overtimeHours;

          tariffTotal += convertItem(
            work.tariffTotal,
            work.exchangeRateToRub,
            work.date,
          );
          tariffNight += convertItem(
            work.tariffNight,
            work.exchangeRateToRub,
            work.date,
          );
          tariffOvertime += convertItem(
            work.tariffOvertime,
            work.exchangeRateToRub,
            work.date,
          );
        }

        prevDate = currentDate;
      }

      monthlyData.add({
        'month': month,
        'amountPiecework': amountPiecework,
        // ✅ Итог теперь включает все три тарифа, как в сводке месяца
        'amountTotal':
            amountPiecework + tariffTotal + tariffNight + tariffOvertime,
        'hours': totalHours,
        'nightHours': nightHours,
        'overtimeHours': overtimeHours,
        'tariffTotal': tariffTotal,
        'tariffNight': tariffNight,
        'tariffOvertime': tariffOvertime,
      });
    }

    return monthlyData;
  }

  Map<String, double> _calculateYearTotals(
    List<Map<String, dynamic>> monthlyData,
  ) {
    double totalPiecework = 0.0;
    double totalAmount = 0.0;

    double totalHours = 0.0;
    double totalNightHours = 0.0;
    double totalOvertimeHours = 0.0;

    double totalTariff = 0.0;
    double totalTariffNight = 0.0;
    double totalTariffOvertime = 0.0;

    for (final monthData in monthlyData) {
      totalPiecework += monthData['amountPiecework'] ?? 0.0;
      totalAmount += monthData['amountTotal'] ?? 0.0;

      totalHours += monthData['hours'] ?? 0.0;
      totalNightHours += monthData['nightHours'] ?? 0.0;
      totalOvertimeHours += monthData['overtimeHours'] ?? 0.0;

      totalTariff += monthData['tariffTotal'] ?? 0.0;
      totalTariffNight += monthData['tariffNight'] ?? 0.0;
      totalTariffOvertime += monthData['tariffOvertime'] ?? 0.0;
    }

    return {
      'totalPiecework': totalPiecework,
      'totalAmount': totalAmount,
      'totalHours': totalHours,
      'totalNightHours': totalNightHours,
      'totalOvertimeHours': totalOvertimeHours,
      'totalTariff': totalTariff,
      'totalTariffNight': totalTariffNight,
      'totalTariffOvertime': totalTariffOvertime,
    };
  }

  String _formatHours(double? hours) {
    if (hours == null || hours <= 0.001) {
      return '';
    }
    final int h = hours.truncate();
    final int m = ((hours - h) * 60).round().clamp(0, 59);
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
  }

  String _formatCurrency(double? amount) {
    if (amount == null || amount <= 0.001) {
      return '';
    }
    return '${_getCurrencyFormat().format(amount)} ${Schedule.getCurrencySymbol(widget.selectedCurrencyCode)}'; // ✅
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _summaryDataFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return Padding(
            padding: const EdgeInsets.all(8),
            child: Text(
              AppLocalizations.of(context)!.noDataForYear(widget.year),
            ),
          );
        }

        final monthlyData = snapshot.data!;
        return _buildYearSummaryTable(monthlyData, context);
      },
    );
  }

  Widget _buildYearSummaryTable(
    List<Map<String, dynamic>> monthlyData,
    BuildContext context,
  ) {
    final yearTotals = _calculateYearTotals(monthlyData);
    final dataTextColor = Theme.of(context).colorScheme.onSurface;

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(8)),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: IntrinsicWidth(
          child: SingleChildScrollView(
            scrollDirection: Axis.vertical,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildTableHeader(dataTextColor, context),
                for (int i = 0; i < 12; i++)
                  _buildTableRow(i, monthlyData, dataTextColor, context),
                _buildYearTotalRow(yearTotals, context),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTableHeader(Color textColor, BuildContext context) {
    const headerBgColor = Color(0xFFF1F8E9);
    const borderColor = Color(0xFFA5D6A7);
    final l10n = AppLocalizations.of(context);

    return Container(
      decoration: BoxDecoration(
        color: headerBgColor,
        border: Border(bottom: BorderSide(color: borderColor, width: 1.5)),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(8),
          topRight: Radius.circular(8),
        ),
      ),
      child: Row(
        children: [
          _buildHeaderCell(
            l10n?.monthsColumn ?? 'Месяцы',
            colMonth,
            borderColor,
          ),
          _buildHeaderCell(
            l10n?.totalPiecework ?? 'Итого (сдельная)',
            colAmount,
            borderColor,
          ),
          _buildHeaderCell(
            l10n?.hoursNightOvertime ?? 'Часы (ноч.) (св.ур.)',
            colHours,
            borderColor,
          ),
          _buildHeaderCell(
            l10n?.tariffNightOvertime ?? 'По тарифу (ноч.) (св.ур.)',
            colTariff,
            borderColor,
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderCell(String text, double width, Color borderColor) {
    return Container(
      width: width,
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
      decoration: BoxDecoration(
        border: Border(right: BorderSide(color: borderColor, width: 1.0)),
      ),
      alignment: Alignment.center,
      child: Text(
        text,
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 14,
          color: Colors.blue,
        ),
        textAlign: TextAlign.center,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  Widget _buildTableRow(
    int monthIndex,
    List<Map<String, dynamic>> monthlyData,
    Color textColor,
    BuildContext context,
  ) {
    final l10n = AppLocalizations.of(context);
    // Используем твои существующие ключи: january, february, ..., december
    final monthNames = [
      l10n?.january ?? 'Январь',
      l10n?.february ?? 'Февраль',
      l10n?.march ?? 'Март',
      l10n?.april ?? 'Апрель',
      l10n?.may ?? 'Май',
      l10n?.june ?? 'Июнь',
      l10n?.july ?? 'Июль',
      l10n?.august ?? 'Август',
      l10n?.september ?? 'Сентябрь',
      l10n?.october ?? 'Октябрь',
      l10n?.november ?? 'Ноябрь',
      l10n?.december ?? 'Декабрь',
    ];

    final monthData = monthlyData.firstWhere(
      (data) => data['month'] == monthIndex + 1,
      orElse: () => {
        'amountPiecework': 0.0,
        'amountTotal': 0.0,
        'hours': 0.0,
        'nightHours': 0.0,
        'overtimeHours': 0.0,
        'tariffTotal': 0.0,
        'tariffNight': 0.0,
        'tariffOvertime': 0.0,
      },
    );

    final double totalSum = (monthData['amountTotal'] as double?) ?? 0.0;
    final double pieceworkSum =
        (monthData['amountPiecework'] as double?) ?? 0.0;
    final double tariffTotal = (monthData['tariffTotal'] as double?) ?? 0.0;
    final double tariffNight = (monthData['tariffNight'] as double?) ?? 0.0;
    final double tariffOvertime =
        (monthData['tariffOvertime'] as double?) ?? 0.0;
    final double hours = (monthData['hours'] as double?) ?? 0.0;
    final double nightHours = (monthData['nightHours'] as double?) ?? 0.0;
    final double overtimeHours = (monthData['overtimeHours'] as double?) ?? 0.0;

    final String fHours = _formatHours(hours);
    final String fNight = _formatHours(nightHours);
    final String fOvertime = _formatHours(overtimeHours);

    const cellBorderColor = Color(0xFFE0E0E0);

    final List<String> hoursParts = [];
    if (fHours.isNotEmpty) hoursParts.add(fHours);
    if (fNight.isNotEmpty) hoursParts.add('($fNight)');
    if (fOvertime.isNotEmpty) hoursParts.add('($fOvertime)');
    final String hoursText = hoursParts.join(' ');

    final String cTotal = _formatCurrency(totalSum);
    final String cPiece = _formatCurrency(pieceworkSum);
    String amountText = '';
    if (cTotal.isNotEmpty) {
      amountText = cPiece.isEmpty ? cTotal : '$cTotal ($cPiece)';
    }

    final String cTariff = _formatCurrency(tariffTotal);
    final String cTariffNight = _formatCurrency(tariffNight);
    final String cTariffOvertime = _formatCurrency(tariffOvertime);

    final List<String> tariffParts = [];
    if (cTariff.isNotEmpty) tariffParts.add(cTariff);
    if (cTariffNight.isNotEmpty) tariffParts.add('($cTariffNight)');
    if (cTariffOvertime.isNotEmpty) tariffParts.add('($cTariffOvertime)');
    final String tariffText = tariffParts.join(' ');

    return Container(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: cellBorderColor, width: 0.5)),
      ),
      child: Row(
        children: [
          _buildTableCell(
            monthNames[monthIndex],
            colMonth,
            cellBorderColor,
            textAlign: TextAlign.left,
          ),
          _buildTableCell(
            amountText,
            colAmount,
            cellBorderColor,
            textAlign: TextAlign.right,
          ),
          _buildTableCell(
            hoursText,
            colHours,
            cellBorderColor,
            textAlign: TextAlign.right,
          ),
          _buildTableCell(
            tariffText,
            colTariff,
            cellBorderColor,
            textAlign: TextAlign.right,
          ),
        ],
      ),
    );
  }

  Widget _buildTableCell(
    String text,
    double width,
    Color borderColor, {
    TextAlign textAlign = TextAlign.center,
  }) {
    return Container(
      width: width,
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
      decoration: BoxDecoration(
        border: Border(right: BorderSide(color: borderColor, width: 0.5)),
      ),
      alignment: Alignment.centerLeft,
      child: Align(
        alignment: textAlign == TextAlign.left
            ? Alignment.centerLeft
            : (textAlign == TextAlign.right
                  ? Alignment.centerRight
                  : Alignment.center),
        child: Text(
          text,
          style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
          textAlign: textAlign,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }

  Widget _buildYearTotalRow(Map<String, double> totals, BuildContext context) {
    final totalHours = _formatHours(totals['totalHours'] ?? 0.0);
    final totalNight = _formatHours(totals['totalNightHours'] ?? 0.0);
    final totalOvertime = _formatHours(totals['totalOvertimeHours'] ?? 0.0);
    final grandTotal = totals['totalAmount'] ?? 0.0;
    final grandPiecework = totals['totalPiecework'] ?? 0.0;
    final fmt = _getCurrencyFormat();

    // ✅ Символ валюты отображения
    final String symbol = Schedule.getCurrencySymbol(
      widget.selectedCurrencyCode,
    );

    final l10n = AppLocalizations.of(context);

    const totalBgColor = Color(0xFFF1F8E9);
    const borderColor = Color(0xFFA5D6A7);

    return Container(
      margin: const EdgeInsets.only(top: 6),
      padding: EdgeInsets.zero,
      decoration: BoxDecoration(
        color: totalBgColor,
        border: Border.all(color: borderColor, width: 1.5),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        children: [
          _buildTotalCell(
            l10n?.totalLabel ?? 'Итого:',
            colMonth,
            borderColor,
            textAlign: TextAlign.left,
          ),
          _buildTotalCell(
            '${fmt.format(grandTotal)} $symbol (${fmt.format(grandPiecework)})', // ✅ символ после итога
            colAmount,
            borderColor,
            textAlign: TextAlign.right,
          ),
          _buildTotalCell(
            '$totalHours ($totalNight) ($totalOvertime)',
            colHours,
            borderColor,
            textAlign: TextAlign.right,
          ),
          _buildTotalCellNoRightBorder(
            '${fmt.format(totals['totalTariff'] ?? 0.0)} $symbol ' // ✅
            '(${fmt.format(totals['totalTariffNight'] ?? 0.0)}) '
            '(${fmt.format(totals['totalTariffOvertime'] ?? 0.0)})',
            colTariff,
            borderColor,
            textAlign: TextAlign.right,
          ),
        ],
      ),
    );
  }

  Widget _buildTotalCellNoRightBorder(
    String text,
    double width,
    Color borderColor, {
    TextAlign textAlign = TextAlign.center,
  }) {
    return Container(
      width: width,
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
      alignment: Alignment.centerLeft,
      child: Align(
        alignment: textAlign == TextAlign.left
            ? Alignment.centerLeft
            : (textAlign == TextAlign.right
                  ? Alignment.centerRight
                  : Alignment.center),
        child: Text(
          text,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 13,
            color: Colors.black,
          ),
          textAlign: textAlign,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }

  Widget _buildTotalCell(
    String text,
    double width,
    Color borderColor, {
    TextAlign textAlign = TextAlign.center,
  }) {
    return Container(
      width: width,
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
      decoration: BoxDecoration(
        border: Border(right: BorderSide(color: borderColor, width: 0.5)),
      ),
      alignment: Alignment.centerLeft,
      child: Align(
        alignment: textAlign == TextAlign.left
            ? Alignment.centerLeft
            : (textAlign == TextAlign.right
                  ? Alignment.centerRight
                  : Alignment.center),
        child: Text(
          text,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 13,
            color: Colors.black,
          ),
          textAlign: textAlign,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }
}

class MonthTariffSummary {
  final double totalHours;
  final double nightHours;
  final double overtimeHours;
  final double tariffTotal;
  final double tariffNight;
  final double tariffOvertime;

  const MonthTariffSummary({
    required this.totalHours,
    required this.nightHours,
    required this.overtimeHours,
    required this.tariffTotal,
    required this.tariffNight,
    required this.tariffOvertime,
  });
}
