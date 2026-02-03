import 'dart:convert';

import '../models/credit_config.dart';
import '../models/credit_purchase_response.dart';
import '../models/credit_transaction.dart';
import 'api_client.dart';

class CreditService {
  CreditService(this._client);
  final ApiClient _client;

  /// Config : prix FCFA par crédit.
  Future<CreditConfig> getConfig() async {
    final response = await _client.get('/credits/config');
    _client.throwIfError(response);
    return CreditConfig.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }

  /// Solde de crédits de l'utilisateur connecté.
  Future<double> getBalance() async {
    final response = await _client.get('/credits/balance');
    _client.throwIfError(response);
    final v = jsonDecode(response.body);
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString()) ?? 0;
  }

  /// Initier un achat de crédits (vendeur/admin).
  Future<CreditPurchaseResponse> purchaseCredits({
    required int credits,
    required String paymentMethod,
  }) async {
    final body = <String, dynamic>{
      'credits': credits,
      'paymentMethod': paymentMethod,
    };
    final response = await _client.post('/credits/purchase', body: body);
    _client.throwIfError(response);
    return CreditPurchaseResponse.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }

  /// Confirmer un achat (après paiement ou en test).
  Future<CreditTransaction> confirmPurchase(int transactionId) async {
    final response = await _client.post('/credits/confirm/$transactionId', body: {});
    _client.throwIfError(response);
    return CreditTransaction.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }

  /// Historique des achats de crédits.
  Future<List<CreditTransaction>> getTransactions() async {
    final response = await _client.get('/credits/transactions');
    _client.throwIfError(response);
    final list = jsonDecode(response.body) as List<dynamic>? ?? [];
    return list.map((e) => CreditTransaction.fromJson(e as Map<String, dynamic>)).toList();
  }
}
