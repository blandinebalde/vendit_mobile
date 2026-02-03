class CreditPurchaseResponse {
  final int transactionId;
  final String? code;
  final String? clientSecret;
  final double amountFcfa;
  final double creditsAdded;
  final String paymentMethod;

  CreditPurchaseResponse({
    required this.transactionId,
    this.code,
    this.clientSecret,
    required this.amountFcfa,
    required this.creditsAdded,
    required this.paymentMethod,
  });

  factory CreditPurchaseResponse.fromJson(Map<String, dynamic> json) {
    return CreditPurchaseResponse(
      transactionId: (json['transactionId'] as num?)?.toInt() ?? 0,
      code: json['code'] as String?,
      clientSecret: json['clientSecret'] as String?,
      amountFcfa: (json['amountFcfa'] as num?)?.toDouble() ?? 0,
      creditsAdded: (json['creditsAdded'] as num?)?.toDouble() ?? 0,
      paymentMethod: json['paymentMethod'] as String? ?? '',
    );
  }
}
