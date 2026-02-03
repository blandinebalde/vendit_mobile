import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/user.dart';
import 'api_client.dart';

class AuthService {
  final ApiClient _client = ApiClient();
  static const _storage = FlutterSecureStorage();
  static const _keyToken = 'vestisen_token';
  static const _keyUser = 'vestisen_user';

  Future<AuthResult> login(String emailOrPhone, String password) async {
    final uri = Uri.parse('$apiUrl/auth/login');
    debugPrint('[API] POST $uri (login)');
    try {
      final response = await http.post(
      uri,
      headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
      body: jsonEncode({
        'emailOrPhone': emailOrPhone,
        'password': password,
      }),
    );
    debugPrint('[API] POST /auth/login -> ${response.statusCode}');

    if (response.statusCode >= 400) {
      String message = 'Email/téléphone ou mot de passe incorrect';
      try {
        final json = jsonDecode(response.body) as Map<String, dynamic>?;
        if (json != null && json['message'] != null) {
          message = json['message'] as String;
        } else if (response.body.isNotEmpty && response.body.length < 200) {
          message = response.body.replaceAll('"', '');
        }
      } catch (_) {}
      debugPrint('[API] Login échoué: $message');
      return AuthResult(success: false, message: message);
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final token = data['token'] as String?;
    if (token == null || token.isEmpty) {
      return AuthResult(success: false, message: 'Réponse serveur invalide');
    }

    final user = _userFromAuthResponse(data);
    _client.setToken(token);
    await _storage.write(key: _keyToken, value: token);
    await _storage.write(key: _keyUser, value: jsonEncode(userToJson(user)));

    debugPrint('[API] Login OK: ${user.email}');
    return AuthResult(success: true, user: user, token: token);
  } catch (e, st) {
    debugPrint('[API] POST /auth/login -> ERREUR: $e');
    debugPrint('[API] $st');
    return AuthResult(success: false, message: 'Connexion impossible: $e');
  }
  }

  User _userFromAuthResponse(Map<String, dynamic> data) {
    return User(
      id: (data['id'] as num).toInt(),
      email: data['email'] as String? ?? '',
      firstName: data['firstName'] as String?,
      lastName: data['lastName'] as String?,
      phone: data['phone'] as String?,
      code: data['code'] as String?,
      address: data['address'] as String?,
      whatsapp: data['whatsapp'] as String?,
      avatarPath: data['avatarPath'] as String?,
      role: _roleToString(data['role']),
      enabled: data['enabled'] as bool? ?? true,
      creditBalance: (data['creditBalance'] as num?)?.toDouble(),
    );
  }

  String _roleToString(dynamic role) {
    if (role == null) return 'USER';
    if (role is String) return role;
    return role.toString().toUpperCase();
  }

  Map<String, dynamic> userToJson(User user) {
    return {
      'id': user.id,
      'email': user.email,
      'firstName': user.firstName,
      'lastName': user.lastName,
      'phone': user.phone,
      'code': user.code,
      'address': user.address,
      'whatsapp': user.whatsapp,
      'avatarPath': user.avatarPath,
      'role': user.role,
      'enabled': user.enabled,
      'creditBalance': user.creditBalance,
    };
  }

  /// Enregistre l'utilisateur en session (après mise à jour profil).
  Future<void> saveUser(User user) async {
    await _storage.write(key: _keyUser, value: jsonEncode(userToJson(user)));
  }

  Future<AuthResult?> getStoredSession() async {
    final token = await _storage.read(key: _keyToken);
    final userJson = await _storage.read(key: _keyUser);
    if (token == null || token.isEmpty || userJson == null) {
      debugPrint('[API] getStoredSession: aucune session');
      return null;
    }
    debugPrint('[API] getStoredSession: session trouvée');
    try {
      final user = User.fromJson(jsonDecode(userJson) as Map<String, dynamic>);
      _client.setToken(token);
      return AuthResult(success: true, user: user, token: token);
    } catch (_) {
      await logout();
      return null;
    }
  }

  Future<AuthResult> register({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    String accountType = 'USER',
    String? phone,
    String? address,
    String? whatsapp,
  }) async {
    final uri = Uri.parse('$apiUrl/auth/register');
    debugPrint('[API] POST $uri (register)');
    final body = <String, dynamic>{
      'accountType': accountType == 'VENDEUR' ? 'VENDEUR' : 'CLIENT',
      'email': email,
      'password': password,
      'firstName': firstName,
      'lastName': lastName,
    };
    if (accountType == 'VENDEUR') {
      if (phone != null && phone.isNotEmpty) body['phone'] = phone;
      if (address != null && address.isNotEmpty) body['address'] = address;
      if (whatsapp != null && whatsapp.isNotEmpty) body['whatsapp'] = whatsapp;
    }
    final response = await http.post(
      uri,
      headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
      body: jsonEncode(body),
    );
    debugPrint('[API] POST /auth/register -> ${response.statusCode}');
    if (response.statusCode >= 400) {
      String message = 'Inscription impossible';
      try {
        final json = jsonDecode(response.body) as Map<String, dynamic>?;
        if (json != null && json['message'] != null) {
          message = json['message'] as String;
        } else if (response.body.isNotEmpty && response.body.length < 200) {
          message = response.body.replaceAll('"', '');
        }
      } catch (_) {}
      debugPrint('[API] Register échoué: $message');
      return AuthResult(success: false, message: message);
    }
    debugPrint('[API] Register OK');
    return AuthResult(
      success: true,
      message: 'Inscription réussie. Vérifiez votre email pour activer le compte.',
    );
  }

  Future<void> logout() async {
    _client.setToken(null);
    await _storage.delete(key: _keyToken);
    await _storage.delete(key: _keyUser);
  }

  ApiClient get client => _client;
}

class AuthResult {
  final bool success;
  final String? message;
  final User? user;
  final String? token;

  AuthResult({
    required this.success,
    this.message,
    this.user,
    this.token,
  });
}
