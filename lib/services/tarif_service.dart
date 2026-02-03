import 'dart:convert';

import '../models/tarif.dart';
import 'api_client.dart';

class TarifService {
  TarifService(this._client);
  final ApiClient _client;

  /// Types de publication actifs (pour le formulaire de création d'annonce).
  Future<List<Tarif>> getTarifs() async {
    final response = await _client.get('/tarifs');
    _client.throwIfError(response);
    final list = jsonDecode(response.body) as List<dynamic>? ?? [];
    return list.map((e) => Tarif.fromJson(e as Map<String, dynamic>)).toList();
  }
}
