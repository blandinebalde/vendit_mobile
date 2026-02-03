class CreditTransaction {
  final int id;
  final String code;
  final double amountFcfa;
  final double creditsAdded;
  final String paymentMethod;
  final String status;
  final String? createdAt;
  final String? paidAt;

  CreditTransaction({
    required this.id,
    required this.code,
    required this.amountFcfa,
    required this.creditsAdded,
    required this.paymentMethod,
    required this.status,
    this.createdAt,
    this.paidAt,
  });

  factory CreditTransaction.fromJson(Map<String, dynamic> json) {
    return CreditTransaction(
      id: (json['id'] as num?)?.toInt() ?? 0,
      code: json['code'] as String? ?? '',
      amountFcfa: (json['amountFcfa'] as num?)?.toDouble() ?? 0,
      creditsAdded: (json['creditsAdded'] as num?)?.toDouble() ?? 0,
      paymentMethod: json['paymentMethod'] as String? ?? '',
      status: json['status'] as String? ?? 'PENDING',
      createdAt: json['createdAt']?.toString(),
      paidAt: json['paidAt']?.toString(),
    );
  }
}
