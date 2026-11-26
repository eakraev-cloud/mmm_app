class CurrencyRate {
  final String code;
  final double value;
  final int nominal;
  final String name;

  CurrencyRate({
    required this.code,
    required this.value,
    required this.nominal,
    required this.name,
  });

  factory CurrencyRate.fromJson(Map<String, dynamic> json) {
    return CurrencyRate(
      code: json['CharCode'],
      value: json['Value'],
      nominal: json['Nominal'],
      name: json['Name'],
    );
  }
}
