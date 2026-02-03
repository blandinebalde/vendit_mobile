import 'dart:convert';

import 'package:image_picker/image_picker.dart' show XFile;

import '../models/user.dart';
import 'api_client.dart';

/// Service pour la mise à jour du profil et de la photo.
class ProfileService {
  ProfileService(this._client);

  final ApiClient _client;

  /// Met à jour les infos du profil. Retourne l'utilisateur mis à jour ou lance une exception.
  Future<User> updateProfile({
    String? firstName,
    String? lastName,
    String? phone,
    String? address,
    String? whatsapp,
  }) async {
    final body = <String, dynamic>{};
    if (firstName != null) body['firstName'] = firstName;
    if (lastName != null) body['lastName'] = lastName;
    if (phone != null) body['phone'] = phone;
    if (address != null) body['address'] = address;
    if (whatsapp != null) body['whatsapp'] = whatsapp;

    final response = await _client.put('/auth/profile', body: body);
    _client.throwIfError(response);
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    return User.fromJson(data);
  }

  /// Upload la photo de profil. Retourne l'utilisateur mis à jour (avec avatarPath).
  Future<User> uploadProfilePhoto(XFile imageFile) async {
    final response = await _client.postMultipartFile('/auth/profile/photo', imageFile);
    _client.throwIfError(response);
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    return User.fromJson(data);
  }
}
