class CreditConfig {
  final int id;
  final double pricePerCreditFcfa;

  CreditConfig({required this.id, required this.pricePerCreditFcfa});

  factory CreditConfig.fromJson(Map<String, dynamic> json) {
    return CreditConfig(
      id: (json['id'] as num?)?.toInt() ?? 0,
      pricePerCreditFcfa: (json['pricePerCreditFcfa'] as num?)?.toDouble() ?? 0,
    );
  }
}
