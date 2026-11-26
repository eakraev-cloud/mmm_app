import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mmm_app/utils/calendar_localizations.dart';
import 'package:mmm_app/l10n/app_localizations.dart';
import 'package:mmm_app/custom_calendar.dart';
import 'package:mmm_app/storage/json_file_storage.dart';
import 'package:mmm_app/models/work_item.dart';
import 'package:mmm_app/widget/month_works_summary_widget.dart';
import 'package:mmm_app/schedule.dart';
import 'package:mmm_app/premium_service.dart';
import 'package:mmm_app/premium_screen.dart';
import 'package:mmm_app/ad_service.dart';

class MonthPickerGrid extends StatelessWidget {
  final DateTime currentMonth;
  final Function(DateTime) onMonthSelected;
  final ThemeData theme;

  // ✅ ДОБАВЛЕНО: данные для конвертации валюты
  final double exchangeRateToRub;
  final String selectedCurrencyCode;
  final double Function(double, double, String, DateTime)? convertFromItem;

  const MonthPickerGrid({
    super.key,
    required this.currentMonth,
    required this.onMonthSelected,
    required this.theme,
    required this.exchangeRateToRub,
    required this.selectedCurrencyCode,
    this.convertFromItem,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (l10n == null) {
      return const SizedBox.shrink();
    }

    final monthNames = CalendarLocalizations.getMonthNames(context);

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: Padding(
        padding: EdgeInsets.all(MediaQuery.of(context).size.width * 0.02),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth.clamp(0.0, 380.0);
            return AspectRatio(
              aspectRatio: 380 / 700,
              child: SizedBox(
                width: width,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildMonthNameRow(context, monthNames, 0, 3),
                    SizedBox(height: 8),
                    _buildMonthIconRow(context, monthNames, 0, 3),
                    SizedBox(height: 16),
                    _buildMonthNameRow(context, monthNames, 3, 6),
                    SizedBox(height: 8),
                    _buildMonthIconRow(context, monthNames, 3, 6),
                    SizedBox(height: 16),
                    _buildMonthNameRow(context, monthNames, 6, 9),
                    SizedBox(height: 8),
                    _buildMonthIconRow(context, monthNames, 6, 9),
                    SizedBox(height: 16),
                    _buildMonthNameRow(context, monthNames, 9, 12),
                    SizedBox(height: 8),
                    _buildMonthIconRow(context, monthNames, 9, 12),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Future<List<WorkItem>> _loadMonthWorksOnce(int year, int month) async {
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

  double _getSummaryScale(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    const baseWidth = 380.0;
    return (screenWidth / baseWidth).clamp(0.8, 1.4);
  }

  Widget _buildHoursSummary({
    required BuildContext context, // ✅ нужен для масштаба
    required double totalHours,
    required double nightHours,
    required double overtimeHours,
    required double tariffTotal,
    required double tariffNight,
    required double tariffOvertime,
    required double totalAmount,
    required NumberFormat currencyFormat,
    required AppLocalizations l10n,
    required String currencySymbol,
  }) {
    final scale = _getSummaryScale(context);

    String formatDuration(double hours) {
      final int h = hours.truncate();
      final int m = ((hours - h) * 60).round().clamp(0, 59);
      return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
    }

    final String formattedTotal = formatDuration(totalHours);
    final String formattedNight = formatDuration(
      totalHours == 0.0 ? 0.0 : nightHours,
    );
    final String formattedOvertime = formatDuration(
      totalHours == 0.0 ? 0.0 : overtimeHours,
    );

    final double fullTariffAmount = tariffTotal + tariffNight + tariffOvertime;
    final double grandTotal = totalAmount + fullTariffAmount;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${l10n.hoursWorkedLabel}: $formattedTotal ($formattedNight) ($formattedOvertime)',
          style: TextStyle(
            fontSize: 14 * scale, // ✅
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '${l10n.tariffLabel}: ${currencyFormat.format(fullTariffAmount)} $currencySymbol '
          '(${currencyFormat.format(tariffNight)} $currencySymbol) '
          '(${currencyFormat.format(tariffOvertime)} $currencySymbol)',
          style: TextStyle(
            fontSize: 14 * scale, // ✅
            fontWeight: FontWeight.bold,
            color: Colors.green,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '${l10n.totalLabel}: ${currencyFormat.format(grandTotal)} $currencySymbol '
          '(${currencyFormat.format(totalAmount)} $currencySymbol)',
          style: TextStyle(
            fontSize: 14 * scale, // ✅
            fontWeight: FontWeight.bold,
            color: Colors.red,
          ),
        ),
      ],
    );
  }

  void _showMonthDetailDialog(
    BuildContext context,
    String monthName,
    int monthNumber,
  ) async {
    // Сначала запрашиваем доступ: премиум/триал → сразу можно; иначе — реклама
    final hasAccess = await _checkAndRequestAccess(context);
    if (!hasAccess) {
      return; // Действие не разрешено
    }

    final selectedYear = currentMonth.year;
    final fullTitle = '$monthName $selectedYear';

    // ignore: use_build_context_synchronously
    final l10n = AppLocalizations.of(context);
    if (l10n == null) return;

    // ignore: use_build_context_synchronously
    final locale = Localizations.localeOf(context);
    final currencyFormat = NumberFormat('#,##0.00', locale.toString());
    final String currencySymbol = Schedule.getCurrencySymbol(
      selectedCurrencyCode,
    );

    final monthWorksFuture = _loadMonthWorksOnce(selectedYear, monthNumber);

    showDialog(
      // ignore: use_build_context_synchronously
      context: context,
      builder: (context) {
        return Dialog(
          insetPadding: const EdgeInsets.all(4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Container(
            padding: const EdgeInsets.all(16),
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.9,
              maxWidth: MediaQuery.of(context).size.width * 0.9,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  fullTitle,
                  style: TextStyle(
                    fontSize: _getAdaptiveFontSize(context, 18),
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                FutureBuilder<List<WorkItem>>(
                  future: monthWorksFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (!snapshot.hasData || snapshot.data!.isEmpty) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildHoursSummary(
                            context: context,
                            totalHours: 0.0,
                            nightHours: 0.0,
                            overtimeHours: 0.0,
                            tariffTotal: 0.0,
                            tariffNight: 0.0,
                            tariffOvertime: 0.0,
                            totalAmount: 0.0,
                            currencyFormat: currencyFormat,
                            l10n: l10n,
                            currencySymbol: currencySymbol,
                          ),
                          const SizedBox(height: 16),
                          Text(l10n.noWorksForMonth),
                        ],
                      );
                    }

                    final monthWorks = snapshot.data!;
                    double displayedTotalHours = 0.0;
                    double displayedNightHours = 0.0;
                    double displayedOvertimeHours = 0.0;
                    double displayedTariffTotal = 0.0;
                    double displayedTariffNight = 0.0;
                    double displayedTariffOvertime = 0.0;
                    double convertedTotalAmount = 0.0;

                    double convertOne(double amount, DateTime date) =>
                        convertFromItem != null
                        ? convertFromItem!(
                            amount,
                            exchangeRateToRub,
                            selectedCurrencyCode,
                            date,
                          )
                        : amount;

                    DateTime? prevDate;

                    for (final work in monthWorks) {
                      final currentDate = DateTime(
                        work.date.year,
                        work.date.month,
                        work.date.day,
                      );

                      final shouldHideDate =
                          prevDate != null &&
                          currentDate.year == prevDate.year &&
                          currentDate.month == prevDate.month &&
                          currentDate.day == prevDate.day;

                      if (!shouldHideDate) {
                        displayedTotalHours += work.hours;
                        displayedNightHours += work.nightHours;
                        displayedOvertimeHours += work.overtimeHours;

                        displayedTariffTotal += convertOne(
                          work.tariffTotal,
                          work.date,
                        );
                        displayedTariffNight += convertOne(
                          work.tariffNight,
                          work.date,
                        );
                        displayedTariffOvertime += convertOne(
                          work.tariffOvertime,
                          work.date,
                        );
                      }

                      convertedTotalAmount += convertOne(work.total, work.date);
                      prevDate = currentDate;
                    }

                    return _buildHoursSummary(
                      context: context,
                      totalHours: displayedTotalHours,
                      nightHours: displayedNightHours,
                      overtimeHours: displayedOvertimeHours,
                      tariffTotal: displayedTariffTotal,
                      tariffNight: displayedTariffNight,
                      tariffOvertime: displayedTariffOvertime,
                      totalAmount: convertedTotalAmount,
                      currencyFormat: currencyFormat,
                      l10n: l10n,
                      currencySymbol: currencySymbol,
                    );
                  },
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: MonthWorksSummaryWidget(
                      year: selectedYear,
                      month: monthNumber,
                      theme: theme,
                      exchangeRateToRub: exchangeRateToRub,
                      selectedCurrencyCode: selectedCurrencyCode,
                      convertFromItem: convertFromItem,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kSelectedColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 32,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.arrow_back, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        l10n.back,
                        style: TextStyle(
                          fontSize: _getAdaptiveFontSize(context, 14),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Возвращает true, если доступ разрешён (премиум ИЛИ триал)
  /// ИЛИ если пользователь прямо сейчас посмотрел рекламу.
  Future<bool> _checkAndRequestAccess(BuildContext context) async {
    final isPremium = await PremiumService.isPremium();
    final trialActive = await PremiumService.isTrialActive();

    if (isPremium || trialActive) {
      return true;
    }

    // ignore: use_build_context_synchronously
    final l10n = AppLocalizations.of(context)!;

    final choice = await showDialog<String>(
      // ignore: use_build_context_synchronously
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.accessLimited),
        content: Text(l10n.monthViewLimitedMessage),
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

    if (choice == 'premium') {
      await Navigator.push(
        // ignore: use_build_context_synchronously
        context,
        MaterialPageRoute(builder: (_) => const PremiumScreen()),
      );
      final newIsPremium = await PremiumService.isPremium();
      final newTrialActive = await PremiumService.isTrialActive();
      return newIsPremium || newTrialActive;
    } else if (choice == 'ad') {
      final watched = await AdService.showRewardedAd();
      if (watched) {
        return true;
      } else {
        if (!context.mounted) return false;
        // ignore: use_build_context_synchronously
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.adUnavailable)));
        return false;
      }
    }

    return false;
  }

  double _getMonthFontSize(BuildContext context, double baseSize) {
    final screenWidth = MediaQuery.of(context).size.width;
    final baseWidth = 380.0;
    final ratio = screenWidth / baseWidth;
    return (baseSize * ratio).clamp(12.0, 22.0);
  }

  Widget _buildMonthNameRow(
    BuildContext context,
    List<String> monthNames,
    int start,
    int end,
  ) {
    return Row(
      children: List.generate(end - start, (index) {
        final monthName = monthNames[start + index];
        final monthIndex = start + index;

        return Expanded(
          child: InkWell(
            onTap: () {
              // Вызываем тот же метод, что и раньше — он теперь сам проверяет доступ
              _showMonthDetailDialog(context, monthName, monthIndex + 1);
            },
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  monthName,
                  style: TextStyle(
                    fontSize: _getMonthFontSize(context, 14),
                    fontWeight: FontWeight.bold,
                    color: Colors.blue,
                  ),
                  maxLines: 1,
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildMonthIconRow(
    BuildContext context,
    List<String> monthNames,
    int start,
    int end,
  ) {
    final baseContainerSize = 70.0;
    final containerSize = _getAdaptiveIconSize(context, baseContainerSize);
    final iconSize = containerSize * 0.99;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 32,
        mainAxisSpacing: 32,
        childAspectRatio: 1.0,
      ),
      itemCount: end - start,
      itemBuilder: (context, index) {
        final monthIndex = start + index;
        return InkWell(
          onTap: () {
            final selectedMonth = DateTime(
              currentMonth.year,
              monthIndex + 1,
              1,
            );
            onMonthSelected(selectedMonth);
          },
          borderRadius: BorderRadius.circular(12.0),
          child: Container(
            width: containerSize,
            height: containerSize,
            padding: EdgeInsets.all(containerSize * 0.07),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12.0),
            ),
            child: Center(
              child: Icon(
                Icons.calendar_month,
                size: iconSize,
                color: Colors.blue,
              ),
            ),
          ),
        );
      },
    );
  }

  double _getAdaptiveIconSize(BuildContext context, double baseSize) {
    final screenWidth = MediaQuery.of(context).size.width;
    final baseWidth = 380.0;
    final ratio = screenWidth / baseWidth;
    return (baseSize * ratio).clamp(40.0, 70.0);
  }

  double _getAdaptiveFontSize(BuildContext context, double baseSize) {
    final screenWidth = MediaQuery.of(context).size.width;
    final baseWidth = 380.0;
    final ratio = screenWidth / baseWidth;
    return (baseSize * ratio).clamp(16.0, 22.0);
  }
}
