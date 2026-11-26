import 'package:uuid/uuid.dart';

class WorkItem {
  final String id;
  String name;
  double price;
  double quantity;
  DateTime date;
  final DateTime createdAt;

  double hours;
  double nightHours;
  double overtimeHours;

  double tariffTotal;
  double tariffNight;
  double tariffOvertime;

  // НОВОЕ: курс валюты к рублю на момент создания записи
  double exchangeRateToRub;

  // Флаг для служебных тарифных строк
  final bool isTariffOnly;

  WorkItem({
    String? id,
    required this.name,
    required this.price,
    required this.quantity,
    required this.date,
    DateTime? createdAt,
    this.hours = 0.0,
    this.nightHours = 0.0,
    this.overtimeHours = 0.0,
    this.tariffTotal = 0.0,
    this.tariffNight = 0.0,
    this.tariffOvertime = 0.0,
    this.exchangeRateToRub = 1.0, // НОВОЕ: дефолт 1.0 = RUB
    this.isTariffOnly = false,
  }) : id = id ?? const Uuid().v4(),
       createdAt = createdAt ?? DateTime.now();

  double get total => price * quantity;

  factory WorkItem.empty() {
    return WorkItem(
      id: 'input-row',
      name: '',
      price: 0.0,
      quantity: 0.0,
      date: DateTime.now().copyWith(
        hour: 0,
        minute: 0,
        second: 0,
        millisecond: 0,
      ),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'price': price,
      'quantity': quantity,
      'date': date.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
      'hours': hours,
      'nightHours': nightHours,
      'overtimeHours': overtimeHours,
      'tariffTotal': tariffTotal,
      'tariffNight': tariffNight,
      'tariffOvertime': tariffOvertime,
      'exchangeRateToRub': exchangeRateToRub, // НОВОЕ
      'isTariffOnly': isTariffOnly,
    };
  }

  factory WorkItem.fromMap(Map<String, dynamic> map) {
    return WorkItem(
      id: map['id'] as String,
      name: map['name'] as String,
      price: map['price'] as double,
      quantity: map['quantity'] as double,
      date: DateTime.parse(map['date'] as String),
      createdAt: DateTime.parse(map['createdAt'] as String),
      hours: (map['hours'] as num?)?.toDouble() ?? 0.0,
      nightHours: (map['nightHours'] as num?)?.toDouble() ?? 0.0,
      overtimeHours: (map['overtimeHours'] as num?)?.toDouble() ?? 0.0,
      tariffTotal: (map['tariffTotal'] as num?)?.toDouble() ?? 0.0,
      tariffNight: (map['tariffNight'] as num?)?.toDouble() ?? 0.0,
      tariffOvertime: (map['tariffOvertime'] as num?)?.toDouble() ?? 0.0,
      exchangeRateToRub:
          (map['exchangeRateToRub'] as num?)?.toDouble() ?? 1.0, // НОВОЕ
      isTariffOnly: map['isTariffOnly'] as bool? ?? false,
    );
  }

  @override
  String toString() {
    return 'WorkItem(id: "$id", name: "$name", total: ${total.toStringAsFixed(2)}, tariffTotal: ${tariffTotal.toStringAsFixed(2)}, exchangeRateToRub: $exchangeRateToRub, date: $date, hours: $hours, nightHours: $nightHours, overtimeHours: $overtimeHours, isTariffOnly: $isTariffOnly)';
  }

  WorkItem copyWith({
    String? id,
    String? name,
    double? price,
    double? quantity,
    DateTime? date,
    DateTime? createdAt,
    double? hours,
    double? nightHours,
    double? overtimeHours,
    double? tariffTotal,
    double? tariffNight,
    double? tariffOvertime,
    double? exchangeRateToRub, // НОВОЕ
    bool? isTariffOnly,
  }) {
    return WorkItem(
      id: id ?? this.id,
      name: name ?? this.name,
      price: price ?? this.price,
      quantity: quantity ?? this.quantity,
      date: date ?? this.date,
      createdAt: createdAt ?? this.createdAt,
      hours: hours ?? this.hours,
      nightHours: nightHours ?? this.nightHours,
      overtimeHours: overtimeHours ?? this.overtimeHours,
      tariffTotal: tariffTotal ?? this.tariffTotal,
      tariffNight: tariffNight ?? this.tariffNight,
      tariffOvertime: tariffOvertime ?? this.tariffOvertime,
      exchangeRateToRub: exchangeRateToRub ?? this.exchangeRateToRub, // НОВОЕ
      isTariffOnly: isTariffOnly ?? this.isTariffOnly,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is WorkItem && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
