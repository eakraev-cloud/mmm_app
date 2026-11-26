import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mmm_app/models/work_item.dart';
import 'package:mmm_app/storage/json_file_storage.dart';
import 'package:mmm_app/l10n/app_localizations.dart';
import 'package:mmm_app/schedule.dart';

class MonthWorksSummaryWidget extends StatelessWidget {
  final int year;
  final int month;
  final ThemeData theme;

  final double exchangeRateToRub;
  final String selectedCurrencyCode;
  final double Function(double, double, String, DateTime)? convertFromItem;

  const MonthWorksSummaryWidget({
    super.key,
    required this.year,
    required this.month,
    required this.theme,
    required this.exchangeRateToRub,
    required this.selectedCurrencyCode,
    this.convertFromItem,
  });

  double _getTableScale(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    const baseWidth = 380.0;
    return (screenWidth / baseWidth).clamp(0.8, 1.4);
  }

  @override
  Widget build(BuildContext context) {
    final currentTheme = theme;
    final isDarkMode = currentTheme.brightness == Brightness.dark;

    final containerColor = isDarkMode
        ? (Colors.grey[800] ?? Colors.black)
        : Colors.white;

    final borderColor = isDarkMode
        ? (Colors.grey[700] ?? Colors.grey)
        : Colors.grey;

    final borderTableColor = isDarkMode
        ? (Colors.grey[700] ?? Colors.grey)
        : Colors.blue;

    // ✅ Считаем масштаб ОДИН раз в build — он доступен и таблице, и ячейкам
    final scale = _getTableScale(context);

    final locale = Localizations.localeOf(context);

    final String currencySymbol = Schedule.getCurrencySymbol(
      selectedCurrencyCode,
    );

    final currencyFormat = NumberFormat('#,##0.00', locale.toString());

    double convert(double amountInScheduleCurrency, DateTime date) =>
        convertFromItem != null
        ? convertFromItem!(
            amountInScheduleCurrency,
            exchangeRateToRub,
            selectedCurrencyCode,
            date,
          )
        : amountInScheduleCurrency;

    return FutureBuilder<List<WorkItem>>(
      future: _loadMonthWorks(),
      builder: (context, snapshot) {
        final l10n = AppLocalizations.of(context);
        if (l10n == null) {
          return const Center(child: Text('Локализация недоступна'));
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const SizedBox.shrink();
        }

        final monthWorks = snapshot.data!;

        final (tableRows, _) = _buildTableRows(
          works: monthWorks,
          theme: currentTheme,
          previousDate: null,
          l10n: l10n,
          currencyFormat: currencyFormat,
          convert: convert,
          currencySymbol: currencySymbol,
          scale: scale, // ✅ теперь переменная объявлена выше
        );

        return Container(
          decoration: BoxDecoration(
            border: Border.all(color: borderColor, width: 1.0),
            borderRadius: BorderRadius.circular(8),
            color: containerColor,
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const AlwaysScrollableScrollPhysics(),
            child: Table(
              columnWidths: {
                0: MaxColumnWidth(
                  FixedColumnWidth(45.0 * scale),
                  IntrinsicColumnWidth(),
                ), // Дата
                1: MaxColumnWidth(
                  FixedColumnWidth(160.0 * scale),
                  IntrinsicColumnWidth(),
                ), // Наименование
                2: MaxColumnWidth(
                  FixedColumnWidth(60.0 * scale),
                  IntrinsicColumnWidth(),
                ), // Кол-во
                3: MaxColumnWidth(
                  FixedColumnWidth(80.0 * scale),
                  IntrinsicColumnWidth(),
                ), // Цена
                4: MaxColumnWidth(
                  FixedColumnWidth(110.0 * scale),
                  IntrinsicColumnWidth(),
                ), // Сумма
                5: MaxColumnWidth(
                  FixedColumnWidth(160.0 * scale),
                  IntrinsicColumnWidth(),
                ), // Часы
                6: MaxColumnWidth(
                  FixedColumnWidth(240.0 * scale),
                  IntrinsicColumnWidth(),
                ), // По тарифу
              },
              border: TableBorder.all(color: borderTableColor, width: 0.5),
              children: tableRows,
            ),
          ),
        );
      },
    );
  }

  String _doubleToStringWithoutTrailingZeros(double value) {
    if (value == value.truncateToDouble()) {
      return value.toInt().toString();
    }
    return value.toString();
  }

  Future<List<WorkItem>> _loadMonthWorks() async {
    final storage = JsonFileStorage();
    final List<WorkItem> allWorks = [];
    final lastDay = DateTime(year, month + 1, 0).day;

    for (int day = 1; day <= lastDay; day++) {
      final date = DateTime(year, month, day);
      final dayWorks = await storage.loadWorksForDate(date);
      allWorks.addAll(dayWorks);
    }
    return allWorks;
  }

  (List<TableRow>, DisplayedHours) _buildTableRows({
    required List<WorkItem> works,
    required ThemeData theme,
    DateTime? previousDate,
    required AppLocalizations l10n,
    required NumberFormat currencyFormat,
    required double Function(double, DateTime) convert,
    required String currencySymbol,
    required double scale,
  }) {
    List<TableRow> rows = [];

    double displayedTotalHours = 0.0;
    double displayedNightHours = 0.0;
    double displayedOvertimeHours = 0.0;

    final isDarkMode = theme.brightness == Brightness.dark;
    final headerTextColor = Colors.blue;
    final cellTextColor = isDarkMode ? Colors.white : Colors.black87;

    rows.add(
      TableRow(
        children: [
          _buildTableCellHeader(
            l10n.workDateColumn,
            headerTextColor,
            scale: scale,
          ),
          _buildTableCellHeader(
            l10n.workNameColumn,
            headerTextColor,
            scale: scale,
          ),
          _buildTableCellHeader(
            l10n.workQuantityColumn,
            headerTextColor,
            alignRight: true,
            scale: scale,
          ),
          _buildTableCellHeader(
            l10n.workPriceColumn,
            headerTextColor,
            alignRight: true,
            scale: scale,
          ),
          _buildTableCellHeader(
            l10n.workTotalColumn,
            headerTextColor,
            alignRight: true,
            scale: scale,
          ),
          _buildTableCellHeader(
            l10n.hoursNightOvertime,
            headerTextColor,
            alignRight: true,
            scale: scale,
          ),
          _buildTableCellHeader(
            l10n.tariffNightOvertime,
            headerTextColor,
            alignRight: true,
            scale: scale,
          ),
        ],
      ),
    );

    for (final work in works) {
      if (work.quantity == 0.0 && work.hours == 0.0) {
        continue;
      }

      final currentDate = DateTime(
        work.date.year,
        work.date.month,
        work.date.day,
      );

      final shouldHideDate =
          previousDate != null &&
          currentDate.year == previousDate.year &&
          currentDate.month == previousDate.month &&
          currentDate.day == previousDate.day;

      if (!shouldHideDate) {
        displayedTotalHours += work.hours;
        displayedNightHours += work.nightHours;
        displayedOvertimeHours += work.overtimeHours;
      }

      rows.add(
        _buildWorkRow(
          work,
          cellTextColor,
          shouldHideDate,
          currencyFormat,
          convert,
          currencySymbol,
          scale,
        ),
      );

      previousDate = currentDate;
    }

    return (
      rows,
      DisplayedHours(
        displayedTotalHours,
        displayedNightHours,
        displayedOvertimeHours,
      ),
    );
  }

  TableCell _buildTableCellHeader(
    String text,
    Color color, {
    bool alignRight = false,
    double scale = 1.0,
  }) {
    return TableCell(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4.0, horizontal: 2.0),
        child: Text(
          text,
          textAlign: alignRight ? TextAlign.right : TextAlign.left,
          style: TextStyle(
            fontSize: 14 * scale,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ),
    );
  }

  Widget _formatHours(
    double totalHours,
    double nightHours,
    double overtimeHours,
    double scale, // ✅ добавлен параметр
  ) {
    String formatDuration(double hours) {
      final int h = hours.truncate();
      final int m = ((hours - h) * 60).round().clamp(0, 59);
      return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
    }

    final String total = formatDuration(totalHours);
    final String night = formatDuration(nightHours);
    final String overtime = formatDuration(overtimeHours);

    return Text(
      '$total ($night) ($overtime)',
      style: TextStyle(fontSize: 14 * scale), // ✅
    );
  }

  Widget _formatTariffLine(
    double total,
    double night,
    double overtime,
    NumberFormat currencyFormat,
    double Function(double, DateTime) convert,
    String currencySymbol,
    DateTime date,
    double scale, // ✅ добавлен параметр
  ) {
    if (total <= 0 && night <= 0 && overtime <= 0) {
      return const Text('');
    }

    final double convertedTotal = convert(total, date);
    final double convertedNight = convert(night, date);
    final double convertedOvertime = convert(overtime, date);
    final double grandTotal =
        convertedTotal + convertedNight + convertedOvertime;

    final String mainSum = currencyFormat.format(grandTotal);
    final String nightSum = currencyFormat.format(convertedNight);
    final String overtimeSum = currencyFormat.format(convertedOvertime);

    return Text(
      '$mainSum $currencySymbol ($nightSum) ($overtimeSum)',
      style: TextStyle(
        fontSize: 14 * scale, // ✅
        fontWeight: FontWeight.bold,
      ),
    );
  }

  TableRow _buildWorkRow(
    WorkItem work,
    Color textColor,
    bool shouldHideDate,
    NumberFormat currencyFormat,
    double Function(double, DateTime) convert,
    String currencySymbol,
    double scale,
  ) {
    return TableRow(
      children: [
        TableCell(
          child: SizedBox(
            width: 45.0 * scale, // ✅
            child: Padding(
              padding: const EdgeInsets.symmetric(
                vertical: 2.0,
                horizontal: 2.0,
              ),
              child: Text(
                shouldHideDate ? '' : DateFormat('dd.MM').format(work.date),
                style: TextStyle(fontSize: 14 * scale, color: textColor), // ✅
              ),
            ),
          ),
        ),
        TableCell(
          child: SizedBox(
            width: 160.0 * scale, // ✅
            child: Padding(
              padding: const EdgeInsets.symmetric(
                vertical: 2.0,
                horizontal: 2.0,
              ),
              child: Text(
                work.name,
                style: TextStyle(fontSize: 14 * scale, color: textColor), // ✅
              ),
            ),
          ),
        ),
        TableCell(
          child: Container(
            width: 60.0 * scale, // ✅
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                vertical: 2.0,
                horizontal: 2.0,
              ),
              child: Text(
                _doubleToStringWithoutTrailingZeros(work.quantity),
                style: TextStyle(fontSize: 14 * scale, color: textColor), // ✅
              ),
            ),
          ),
        ),
        TableCell(
          child: Container(
            width: 80.0 * scale, // ✅
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                vertical: 2.0,
                horizontal: 2.0,
              ),
              child: Text(
                _doubleToStringWithoutTrailingZeros(work.price),
                style: TextStyle(fontSize: 14 * scale, color: textColor), // ✅
              ),
            ),
          ),
        ),
        TableCell(
          child: Container(
            width: 110.0 * scale, // ✅
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                vertical: 2.0,
                horizontal: 2.0,
              ),
              child: Text(
                '${currencyFormat.format(convert(work.price * work.quantity, work.date))} $currencySymbol',
                style: TextStyle(
                  fontSize: 14 * scale, // ✅
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),
            ),
          ),
        ),
        TableCell(
          child: Container(
            width: 160.0 * scale, // ✅
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                vertical: 2.0,
                horizontal: 2.0,
              ),
              child: shouldHideDate
                  ? const Text('')
                  : _formatHours(
                      work.hours,
                      work.nightHours,
                      work.overtimeHours,
                      scale,
                    ),
            ),
          ),
        ),
        TableCell(
          child: Container(
            width: 240.0 * scale, // ✅
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                vertical: 2.0,
                horizontal: 2.0,
              ),
              child: shouldHideDate
                  ? const Text('')
                  : _formatTariffLine(
                      work.tariffTotal,
                      work.tariffNight,
                      work.tariffOvertime,
                      currencyFormat,
                      convert,
                      currencySymbol,
                      work.date,
                      scale,
                    ),
            ),
          ),
        ),
      ],
    );
  }
}

class DisplayedHours {
  final double total;
  final double night;
  final double overtime;

  const DisplayedHours(this.total, this.night, [this.overtime = 0.0]);
}
