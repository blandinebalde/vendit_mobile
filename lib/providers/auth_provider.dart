import 'package:flutter/foundation.dart';

import '../models/user.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';

class AuthProvider with ChangeNotifier {
  final AuthService _auth = AuthService();

  User? _user;
  String? _token;
  bool _loading = true;
  String? _error;

  User? get user => _user;
  String? get token => _token;
  bool get loading => _loading;
  String? get error => _error;
  bool get isAuthenticated => _user != null && _token != null;

  AuthService get authService => _auth;
  ApiClient get apiClient => _auth.client;

  Future<void> init() async {
    _loading = true;
    _error = null;
    notifyListeners();

    final session = await _auth.getStoredSession();
    if (session != null) {
      _user = session.user;
      _token = session.token;
    } else {
      _user = null;
      _token = null;
    }
    _loading = false;
    notifyListeners();
  }

  Future<bool> login(String emailOrPhone, String password) async {
    _loading = true;
    _error = null;
    notifyListeners();

    final result = await _auth.login(emailOrPhone, password);
    _loading = false;

    if (result.success && result.user != null) {
      _user = result.user;
      _token = result.token;
      _error = null;
      notifyListeners();
      return true;
    }
    _error = result.message ?? 'Échec de connexion';
    notifyListeners();
    return false;
  }

  Future<void> logout() async {
    await _auth.logout();
    _user = null;
    _token = null;
    _error = null;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  /// Met à jour le solde de crédits affiché (après achat de crédits).
  void refreshCreditBalance(double newBalance) {
    if (_user == null) return;
    _user = User(
      id: _user!.id,
      email: _user!.email,
      firstName: _user!.firstName,
      lastName: _user!.lastName,
      phone: _user!.phone,
      code: _user!.code,
      address: _user!.address,
      whatsapp: _user!.whatsapp,
      avatarPath: _user!.avatarPath,
      role: _user!.role,
      enabled: _user!.enabled,
      creditBalance: newBalance,
    );
    notifyListeners();
  }

  /// Met à jour l'utilisateur affiché (après édition du profil) et persiste en session.
  Future<void> updateUser(User user) async {
    _user = user;
    await _auth.saveUser(user);
    notifyListeners();
  }
}
