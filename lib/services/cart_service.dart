import 'dart:convert';

import '../models/annonce.dart';
import 'api_client.dart';

class CartService {
  CartService(this._client);
  final ApiClient _client;

  /// Récupère le panier du client (liste d'annonces).
  Future<List<Annonce>> getCart() async {
    final response = await _client.get('/cart');
    _client.throwIfError(response);
    if (response.body.isEmpty) return [];
    final list = jsonDecode(response.body) as List<dynamic>? ?? [];
    return list.map((e) => Annonce.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// Ajoute une annonce au panier.
  Future<void> addToCart(int annonceId) async {
    final response = await _client.post('/cart/annonce/$annonceId', body: {});
    _client.throwIfError(response);
  }

  /// Retire une annonce du panier.
  Future<void> removeFromCart(int annonceId) async {
    final response = await _client.delete('/cart/annonce/$annonceId');
    _client.throwIfError(response);
  }
}
