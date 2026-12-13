import 'dart:convert';
import '../../core/storage/secure_storage_service.dart';
import '../models/user_model.dart';
import '../providers/cineflow_api_provider.dart';

class AuthRepository {
  final CineflowApiProvider api;
  final SecureStorageService storage;

  AuthRepository({required this.api, required this.storage});

  Future<UserModel> register({
    required String fullName,
    required String email,
    String? phone,
    required String password,
    required String passwordConfirmation,
    String preferredLanguage = 'en',
  }) async {
    final res = await api.register({
      'full_name': fullName,
      'email': email,
      if (phone != null && phone.isNotEmpty) 'phone': phone,
      'password': password,
      'password_confirmation': passwordConfirmation,
      'preferred_language': preferredLanguage,
      'device_name': 'flutter-mobile',
    });

    final data = Map<String, dynamic>.from(res['data'] as Map);
    final token = (data['token'] ?? '').toString();
    final user = UserModel.fromJson(Map<String, dynamic>.from(data['user'] as Map));

    await storage.saveToken(token);
    await storage.saveUserJson(jsonEncode(user.toJson()));
    return user;
  }

  Future<UserModel> login({required String email, required String password}) async {
    final res = await api.login({
      'email': email,
      'password': password,
      'device_name': 'flutter-mobile',
    });

    final data = Map<String, dynamic>.from(res['data'] as Map);
    final token = (data['token'] ?? '').toString();
    final user = UserModel.fromJson(Map<String, dynamic>.from(data['user'] as Map));

    await storage.saveToken(token);
    await storage.saveUserJson(jsonEncode(user.toJson()));
    return user;
  }

  Future<UserModel?> restoreSession() async {
    final token = await storage.getToken();
    if (token == null || token.isEmpty) return null;

    final res = await api.me();
    final user = UserModel.fromJson(Map<String, dynamic>.from(res['data'] as Map));
    await storage.saveUserJson(jsonEncode(user.toJson()));
    return user;
  }

  Future<UserModel?> loadCachedUserOffline() async {
    final token = await storage.getToken();
    if (token == null || token.isEmpty) return null;
    final raw = await storage.getUserJson();
    if (raw == null || raw.isEmpty) return null;
    return UserModel.fromJson(Map<String, dynamic>.from(jsonDecode(raw) as Map));
  }

  Future<UserModel> updateProfile({
    String? fullName,
    String? phone,
    String? preferredLanguage,
  }) async {
    final res = await api.updateProfile({
      'full_name': ?fullName,
      'phone': ?phone,
      'preferred_language': ?preferredLanguage,
    });
    final user = UserModel.fromJson(Map<String, dynamic>.from(res['data'] as Map));
    await storage.saveUserJson(jsonEncode(user.toJson()));
    return user;
  }

  Future<void> logout() async {
    try {
      await api.logout();
    } catch (_) {
      // Clear local session even if server unreachable
    } finally {
      await storage.clearAll();
    }
  }
}
