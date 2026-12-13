import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/network/api_exception.dart';
import '../../data/models/user_model.dart';
import '../../data/repositories/auth_repository.dart';
import '../../routes/app_routes.dart';

class AuthController extends GetxController {
  final AuthRepository _authRepo;
  AuthController(this._authRepo);

  final currentUser = Rxn<UserModel>();
  final isLoading = false.obs;
  final errorMessage = RxnString();

  bool get isLoggedIn => currentUser.value != null;

  Future<void> bootstrapSession() async {
    try {
      final user = await _authRepo.restoreSession();
      currentUser.value = user;
    } on ApiException catch (e) {
      if (e.type == ApiErrorType.noInternet) {
        currentUser.value = await _authRepo.loadCachedUserOffline();
      } else {
        currentUser.value = null;
      }
    } catch (_) {
      currentUser.value = null;
    }
  }

  Future<bool> login(String email, String password) async {
    isLoading.value = true;
    errorMessage.value = null;
    try {
      currentUser.value = await _authRepo.login(email: email.trim(), password: password);
      return true;
    } on ApiException catch (e) {
      errorMessage.value = e.message;
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  Future<bool> register({
    required String fullName,
    required String email,
    String? phone,
    required String password,
    required String passwordConfirmation,
  }) async {
    isLoading.value = true;
    errorMessage.value = null;
    try {
      currentUser.value = await _authRepo.register(
        fullName: fullName.trim(),
        email: email.trim(),
        phone: phone?.trim(),
        password: password,
        passwordConfirmation: passwordConfirmation,
      );
      return true;
    } on ApiException catch (e) {
      errorMessage.value = e.message;
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> updateProfile({String? fullName, String? phone, String? language}) async {
    isLoading.value = true;
    try {
      currentUser.value = await _authRepo.updateProfile(
        fullName: fullName,
        phone: phone,
        preferredLanguage: language,
      );
      Get.snackbar('Profile Updated', 'Your changes have been saved.',
          snackPosition: SnackPosition.BOTTOM);
    } on ApiException catch (e) {
      Get.snackbar('Update Failed', e.message,
          backgroundColor: Colors.red.shade900, colorText: Colors.white);
    } finally {
      isLoading.value = false;
    }
  }

  void handleSessionExpired() {
    currentUser.value = null;
    if (Get.currentRoute != AppRoutes.login) {
      Get.snackbar(
        'Session Expired',
        'Please sign in again to continue.',
        snackPosition: SnackPosition.TOP,
        backgroundColor: Colors.red.shade900,
        colorText: Colors.white,
      );
      Get.offAllNamed(AppRoutes.login);
    }
  }

  Future<void> logout() async {
    await _authRepo.logout();
    currentUser.value = null;
    Get.offAllNamed(AppRoutes.login);
  }
}
