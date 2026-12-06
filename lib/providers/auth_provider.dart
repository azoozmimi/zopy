import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import '../core/config/api_config.dart';
import '../core/constants/api_endpoints.dart';
import '../core/services/api_service.dart';
import '../core/services/storage_service.dart';
import '../models/user.dart';

enum AuthStatus {
  initial,
  authenticated,
  unauthenticated,
  loading,
}

class AuthProvider extends ChangeNotifier {
  AuthStatus _status = AuthStatus.initial;
  User? _user;
  String? _errorMessage;
  Future<void>? _authCheckFuture;

  AuthStatus get status => _status;
  User? get user => _user;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _status == AuthStatus.authenticated && _user != null;

  AuthProvider() {
    _authCheckFuture = checkAuth();
  }

  Future<void> ensureAuthChecked() async {
    _authCheckFuture ??= checkAuth();
    await _authCheckFuture;
  }

  Future<void> checkAuth() async {
    _status = AuthStatus.loading;
    notifyListeners();

    try {
      // Check if custom base url saved
      final savedBaseUrl = await StorageService.getBaseUrl();
      if (savedBaseUrl != null && savedBaseUrl.isNotEmpty) {
        ApiEndpoints.setBaseUrl(savedBaseUrl);
      }

      final token = await StorageService.getToken();
      final cachedUser = await StorageService.getUser();

      if (token != null && token.isNotEmpty && cachedUser != null) {
        _user = cachedUser;
        _status = AuthStatus.authenticated;
        notifyListeners();

        // Refresh profile from server in background without blocking startup
        _refreshProfileInBackground();
      } else {
        _user = null;
        _status = AuthStatus.unauthenticated;
        notifyListeners();
      }
    } catch (_) {
      _user = null;
      _status = AuthStatus.unauthenticated;
      notifyListeners();
    }
  }

  Future<void> _refreshProfileInBackground() async {
    try {
      final res = await ApiService.get(ApiEndpoints.profile);
      if (res.statusCode == 200) {
        _user = User.fromJson(res.data);
        await StorageService.saveUser(_user!);
        notifyListeners();
      }
    } on DioException catch (e) {
      // Only sign out if tokens were explicitly cleared after refresh failure
      if (e.response?.statusCode == 401) {
        final remainingToken = await StorageService.getToken();
        if (remainingToken == null || remainingToken.isEmpty) {
          await StorageService.clearUser();
          _user = null;
          _status = AuthStatus.unauthenticated;
          notifyListeners();
        }
      }
    } catch (_) {
      // Keep cached user session if offline or server temporarily unreachable
    }
  }

  Future<bool> login(String identifier, String password) async {
    _status = AuthStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      final res = await ApiService.post(
        ApiEndpoints.login,
        data: {'identifier': identifier, 'password': password},
      );

      if (res.statusCode == 200) {
        final data = res.data;
        final token = data['token'] as String;
        final refreshToken = data['refreshToken'] as String;
        _user = User.fromJson(data);

        await StorageService.saveTokens(token: token, refreshToken: refreshToken);
        await StorageService.saveUser(_user!);

        _status = AuthStatus.authenticated;
        notifyListeners();
        return true;
      } else {
        _errorMessage = res.data['message'] ?? 'فشل تسجيل الدخول';
        _status = AuthStatus.unauthenticated;
        notifyListeners();
        return false;
      }
    } on DioException catch (e) {
      _errorMessage = ApiErrorHelper.formatError(e);
      _status = AuthStatus.unauthenticated;
      notifyListeners();
      return false;
    } catch (e) {
      _errorMessage = 'حدث خطأ غير متوقع';
      _status = AuthStatus.unauthenticated;
      notifyListeners();
      return false;
    }
  }

  Future<bool> register({
    required String fullName,
    required String email,
    required String username,
    required String password,
    String? studentId,
    required String joiningCode,
  }) async {
    _status = AuthStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      final res = await ApiService.post(
        ApiEndpoints.register,
        data: {
          'fullName': fullName,
          'email': email,
          'username': username,
          'password': password,
          'studentId': studentId,
          'joiningCode': joiningCode,
        },
      );

      if (res.statusCode == 200) {
        final data = res.data;
        final token = data['token'] as String;
        final refreshToken = data['refreshToken'] as String;
        _user = User.fromJson(data);

        await StorageService.saveTokens(token: token, refreshToken: refreshToken);
        await StorageService.saveUser(_user!);

        _status = AuthStatus.authenticated;
        notifyListeners();
        return true;
      } else {
        _errorMessage = res.data['message'] ?? 'فشل إنشاء الحساب';
        _status = AuthStatus.unauthenticated;
        notifyListeners();
        return false;
      }
    } on DioException catch (e) {
      _errorMessage = ApiErrorHelper.formatError(e);
      _status = AuthStatus.unauthenticated;
      notifyListeners();
      return false;
    } catch (e) {
      _errorMessage = 'حدث خطأ غير متوقع';
      _status = AuthStatus.unauthenticated;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    try {
      final refreshToken = await StorageService.getRefreshToken();
      if (refreshToken != null && refreshToken.isNotEmpty) {
        await ApiService.post(
          ApiEndpoints.logout,
          data: {'refreshToken': refreshToken},
        ).timeout(const Duration(seconds: 3));
      }
    } catch (_) {
      // Offline or unreachable server should not block local logout
    }

    try {
      await StorageService.clearTokens();
      await StorageService.clearUser();
    } catch (_) {
      // Ensure in-memory auth state is always cleared
    } finally {
      _user = null;
      _errorMessage = null;
      _status = AuthStatus.unauthenticated;
      _authCheckFuture = Future.value();
      notifyListeners();
    }
  }

  Future<bool> updateProfile({required String fullName, String? studentId}) async {
    try {
      final res = await ApiService.put(
        ApiEndpoints.profile,
        data: {
          'fullName': fullName.trim(),
          'studentId': studentId?.trim().isEmpty == true ? null : studentId?.trim(),
        },
      );
      if (res.statusCode == 200) {
        final profileRes = await ApiService.get(ApiEndpoints.profile);
        if (profileRes.statusCode == 200) {
          _user = User.fromJson(profileRes.data);
          await StorageService.saveUser(_user!);
          notifyListeners();
        }
        return true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> changePassword(String currentPassword, String newPassword) async {
    try {
      final res = await ApiService.post(
        ApiEndpoints.changePassword,
        data: {
          'currentPassword': currentPassword,
          'newPassword': newPassword,
        },
      );
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}
