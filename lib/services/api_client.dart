import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart' show XFile;

import '../config/api_config.dart';

/// Client HTTP de base : en-tête Authorization et parsing des erreurs.
class ApiClient {
  final String baseUrl = apiUrl;
  String? _token;

  void setToken(String? token) {
    _token = token;
  }

  Map<String, String> get _headers {
    final headers = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (_token != null && _token!.isNotEmpty) {
      headers['Authorization'] = 'Bearer $_token';
    }
    return headers;
  }

  bool get _hasAuth => _token != null && _token!.isNotEmpty;

  Future<http.Response> get(
    String path, {
    Map<String, String>? queryParameters,
  }) async {
    var uri = Uri.parse('$baseUrl$path');
    if (queryParameters != null && queryParameters.isNotEmpty) {
      uri = uri.replace(queryParameters: queryParameters);
    }
    debugPrint('[API] GET $uri (auth: $_hasAuth)');
    try {
      final response = await http.get(uri, headers: _headers);
      debugPrint('[API] GET $path -> ${response.statusCode}');
      return response;
    } catch (e, st) {
      debugPrint('[API] GET $path -> ERREUR: $e');
      debugPrint('[API] $st');
      rethrow;
    }
  }

  Future<http.Response> post(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final uri = Uri.parse('$baseUrl$path');
    debugPrint('[API] POST $uri (auth: $_hasAuth)');
    try {
      final response = await http.post(
        uri,
        headers: _headers,
        body: body != null ? jsonEncode(body) : null,
      );
      debugPrint('[API] POST $path -> ${response.statusCode}');
      return response;
    } catch (e, st) {
      debugPrint('[API] POST $path -> ERREUR: $e');
      debugPrint('[API] $st');
      rethrow;
    }
  }

  Future<http.Response> put(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final uri = Uri.parse('$baseUrl$path');
    debugPrint('[API] PUT $uri (auth: $_hasAuth)');
    try {
      final response = await http.put(
        uri,
        headers: _headers,
        body: body != null ? jsonEncode(body) : null,
      );
      debugPrint('[API] PUT $path -> ${response.statusCode}');
      return response;
    } catch (e, st) {
      debugPrint('[API] PUT $path -> ERREUR: $e');
      debugPrint('[API] $st');
      rethrow;
    }
  }

  Future<http.Response> delete(String path) async {
    final uri = Uri.parse('$baseUrl$path');
    debugPrint('[API] DELETE $uri (auth: $_hasAuth)');
    try {
      final response = await http.delete(uri, headers: _headers);
      debugPrint('[API] DELETE $path -> ${response.statusCode}');
      return response;
    } catch (e, st) {
      debugPrint('[API] DELETE $path -> ERREUR: $e');
      debugPrint('[API] $st');
      rethrow;
    }
  }

  /// POST multipart avec un seul fichier (clé "file"). Pour photo de profil.
  Future<http.Response> postMultipartFile(String path, XFile file) async {
    final uri = Uri.parse('$baseUrl$path');
    debugPrint('[API] POST multipart (file) $uri (auth: $_hasAuth)');
    try {
      final request = http.MultipartRequest('POST', uri);
      if (_token != null && _token!.isNotEmpty) {
        request.headers['Authorization'] = 'Bearer $_token';
      }
      final bytes = await file.readAsBytes();
      final name = file.name;
      request.files.add(http.MultipartFile.fromBytes(
        'file',
        bytes,
        filename: name.isNotEmpty ? name : 'image.jpg',
      ));
      final streamed = await request.send();
      final response = await http.Response.fromStream(streamed);
      debugPrint('[API] POST multipart $path -> ${response.statusCode}');
      return response;
    } catch (e, st) {
      debugPrint('[API] POST multipart $path -> ERREUR: $e');
      debugPrint('[API] $st');
      rethrow;
    }
  }

  /// POST multipart/form-data (ex: upload de photos). Clé "files" pour chaque fichier.
  /// Utilise un nom de fichier avec extension .jpg pour que le backend accepte toujours (image_picker peut renvoyer un nom sans extension sur mobile).
  Future<http.Response> postMultipart(String path, List<XFile> files) async {
    final uri = Uri.parse('$baseUrl$path');
    debugPrint('[API] POST multipart $uri (auth: $_hasAuth) ${files.length} file(s)');
    try {
      final request = http.MultipartRequest('POST', uri);
      if (_token != null && _token!.isNotEmpty) {
        request.headers['Authorization'] = 'Bearer $_token';
      }
      request.headers['Accept'] = 'application/json';
      int index = 0;
      for (final xfile in files) {
        final bytes = await xfile.readAsBytes();
        final rawName = xfile.name;
        final String filename = _multipartFilename(rawName, index);
        request.files.add(http.MultipartFile.fromBytes(
          'files',
          bytes,
          filename: filename,
        ));
        index++;
      }
      final streamed = await request.send();
      final response = await http.Response.fromStream(streamed);
      debugPrint('[API] POST multipart $path -> ${response.statusCode}');
      return response;
    } catch (e, st) {
      debugPrint('[API] POST multipart $path -> ERREUR: $e');
      debugPrint('[API] $st');
      rethrow;
    }
  }

  static const _imageExtensions = ['.jpg', '.jpeg', '.png', '.webp', '.gif'];

  static String _multipartFilename(String? rawName, int index) {
    if (rawName != null && rawName.isNotEmpty) {
      final lower = rawName.toLowerCase();
      for (final ext in _imageExtensions) {
        if (lower.endsWith(ext)) return rawName;
      }
      final lastDot = rawName.lastIndexOf('.');
      if (lastDot > 0 && lastDot < rawName.length - 1) {
        final ext = rawName.substring(lastDot).toLowerCase();
        if (_imageExtensions.contains(ext)) return rawName;
      }
    }
    return 'image_$index.jpg';
  }

  /// Lance une exception avec le message d'erreur si status >= 400.
  void throwIfError(http.Response response) {
    if (response.statusCode >= 400) {
      debugPrint('[API] Erreur HTTP ${response.statusCode} body: ${response.body.isEmpty ? "(vide)" : response.body.length > 200 ? "${response.body.substring(0, 200)}..." : response.body}');
      String message = 'Erreur ${response.statusCode}';
      try {
        final json = jsonDecode(response.body) as Map<String, dynamic>?;
        if (json != null && json['message'] != null) {
          message = json['message'] as String;
        } else if (response.body.isNotEmpty) {
          message = response.body;
        }
      } catch (_) {}
      debugPrint('[API] Erreur HTTP ${response.statusCode}: $message');
      throw ApiException(message, statusCode: response.statusCode);
    }
  }
}

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}
