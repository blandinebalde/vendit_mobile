import 'dart:convert';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:image_picker/image_picker.dart' show XFile;

import '../models/annonce.dart';
import '../models/category.dart';
import '../models/page_response.dart';
import 'api_client.dart';

class AnnonceService {
  AnnonceService(this._client);
  final ApiClient _client;

  /// Catalogue public (annonces approuvées) avec pagination et filtres optionnels.
  /// Le backend attend page, pageSize, sortBy, sortDir (comme le front web).
  Future<PageResponse<Annonce>> getPublicAnnonces({
    int page = 0,
    int size = 20,
    String sortBy = 'publicationType',
    String sortDir = 'DESC',
    String? search,
    int? categoryId,
    double? minPrice,
    double? maxPrice,
  }) async {
    final params = <String, String>{
      'page': page.toString(),
      'pageSize': size.toString(),
      'sortBy': sortBy,
      'sortDir': sortDir,
    };
    if (search != null && search.isNotEmpty) params['search'] = search;
    if (categoryId != null) params['categoryId'] = categoryId.toString();
    if (minPrice != null) params['minPrice'] = minPrice.toString();
    if (maxPrice != null) params['maxPrice'] = maxPrice.toString();

    debugPrint('[API] getPublicAnnonces page=$page pageSize=$size sortBy=$sortBy sortDir=$sortDir');
    final response = await _client.get('/annonces/public', queryParameters: params);
    debugPrint('[API] getPublicAnnonces response: ${response.statusCode} body.length=${response.body.length}');
    if (response.body.isEmpty) {
      debugPrint('[API] getPublicAnnonces: body vide');
    } else if (response.body.length < 500) {
      debugPrint('[API] getPublicAnnonces body: ${response.body}');
    } else {
      debugPrint('[API] getPublicAnnonces body (début): ${response.body.substring(0, 500)}...');
    }
    _client.throwIfError(response);
    final json = jsonDecode(response.body) as Map<String, dynamic>;
    final pageResponse = PageResponse.fromJson(json, (e) => Annonce.fromJson(e));
    debugPrint('[API] getPublicAnnonces OK: ${pageResponse.content.length} annonces, total=${pageResponse.totalElements}');
    return pageResponse;
  }

  /// Détail d'une annonce publique.
  Future<Annonce> getPublicAnnonce(int id) async {
    final response = await _client.get('/annonces/public/$id');
    _client.throwIfError(response);
    return Annonce.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }

  /// Mes annonces (vendeur) — nécessite auth.
  Future<PageResponse<Annonce>> getMyAnnonces({int page = 0, int size = 20}) async {
    final response = await _client.get(
      '/annonces/my-annonces',
      queryParameters: {'page': page.toString(), 'size': size.toString()},
    );
    _client.throwIfError(response);
    final json = jsonDecode(response.body) as Map<String, dynamic>;
    return PageResponse.fromJson(json, (e) => Annonce.fromJson(e));
  }

  /// Historique d'achats du client (annonces achetées).
  Future<List<Annonce>> getMyPurchases() async {
    final response = await _client.get('/annonces/my-purchases');
    _client.throwIfError(response);
    if (response.body.isEmpty) return [];
    final list = jsonDecode(response.body) as List<dynamic>? ?? [];
    return list.map((e) => Annonce.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// Confirmer l'achat d'une annonce (client) : retire du panier et marque vendue.
  Future<Annonce> buyAnnonce(int annonceId) async {
    final response = await _client.post('/annonces/$annonceId/buy', body: {});
    _client.throwIfError(response);
    return Annonce.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }

  /// Créer une annonce (vendeur). Retourne l'annonce créée (sans photos).
  Future<Annonce> createAnnonce(Map<String, dynamic> body) async {
    final response = await _client.post('/annonces', body: body);
    _client.throwIfError(response);
    return Annonce.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }

  /// Upload des photos pour une annonce (multipart).
  Future<Annonce> uploadPhotos(int annonceId, List<XFile> files) async {
    final response = await _client.postMultipart('/annonces/$annonceId/photos', files);
    _client.throwIfError(response);
    return Annonce.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }

  /// Catégories actives.
  Future<List<Category>> getCategories() async {
    debugPrint('[API] getCategories');
    final response = await _client.get('/categories');
    debugPrint('[API] getCategories response: ${response.statusCode} body.length=${response.body.length}');
    if (response.body.isNotEmpty && response.body.length < 300) {
      debugPrint('[API] getCategories body: ${response.body}');
    }
    _client.throwIfError(response);
    final list = jsonDecode(response.body) as List<dynamic>? ?? [];
    final categories = list.map((e) => Category.fromJson(e as Map<String, dynamic>)).toList();
    debugPrint('[API] getCategories OK: ${categories.length} catégories');
    return categories;
  }
}