import 'dart:convert';

import '../models/annonce.dart';
import '../models/page_response.dart';
import 'api_client.dart';

class AdminService {
  AdminService(this._client);
  final ApiClient _client;

  /// Liste toutes les annonces (admin) — on filtre PENDING côté UI pour l’admin allégé.
  Future<PageResponse<Annonce>> getAnnonces({int page = 0, int size = 20}) async {
    final response = await _client.get(
      '/admin/annonces',
      queryParameters: {'page': page.toString(), 'size': size.toString()},
    );
    _client.throwIfError(response);
    final json = jsonDecode(response.body) as Map<String, dynamic>;
    return PageResponse.fromJson(json, (e) => Annonce.fromJson(e as Map<String, dynamic>));
  }

  /// Nombre d'annonces en attente d'approbation (pour notifier l'admin).
  Future<int> getPendingCount() async {
    final response = await _client.get(
      '/admin/annonces',
      queryParameters: {'page': '0', 'size': '100'},
    );
    _client.throwIfError(response);
    final json = jsonDecode(response.body) as Map<String, dynamic>;
    final content = json['content'] as List<dynamic>? ?? [];
    int count = 0;
    for (final e in content) {
      final status = (e as Map<String, dynamic>)['status'];
      final s = status is String ? status : status?.toString() ?? '';
      if (s.toUpperCase() == 'PENDING') {
        count++;
      }
    }
    return count;
  }

  /// Détail d'une annonce (tous statuts) pour l'admin — permet de voir les annonces en attente.
  Future<Annonce> getAnnonceById(int id) async {
    final response = await _client.get('/admin/annonces/$id');
    _client.throwIfError(response);
    return Annonce.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }

  Future<Annonce> approveAnnonce(int id) async {
    final response = await _client.post('/admin/annonces/$id/approve');
    _client.throwIfError(response);
    return Annonce.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }

  Future<Annonce> rejectAnnonce(int id) async {
    final response = await _client.post('/admin/annonces/$id/reject');
    _client.throwIfError(response);
    return Annonce.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }
}
