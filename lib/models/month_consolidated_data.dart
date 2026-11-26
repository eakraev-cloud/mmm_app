class MonthConsolidatedData {
  final Duration totalWorkHours;
  final Duration nightHours;
  final int totalWorkItems;
  final double totalRevenueRUB;
  final Map<String, double> currencyRates;

  const MonthConsolidatedData({
    required this.totalWorkHours,
    required this.nightHours,
    required this.totalWorkItems,
    required this.totalRevenueRUB,
    required this.currencyRates,
  });
}
