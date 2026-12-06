import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/user.dart';
import '../config/api_config.dart';

class StorageService {
  static const _storage = FlutterSecureStorage();
  static const String _keyToken = 'access_token';
  static const String _keyRefreshToken = 'refresh_token';
  static const String _keyUser = 'cached_user';
  static const String _keyLocale = 'app_locale';
  static const String _keyTheme = 'app_theme';
  static const String _keyOnboarding = 'onboarding_done';
  static const String _keyBaseUrl = 'server_base_url';
  static const String _keyRemind3Days = 'notif_remind_3_days';
  static const String _keyRemind1Day = 'notif_remind_1_day';
  static const String _keyRemind3Hours = 'notif_remind_3_hours';
  static const String _keySystemNotifsEnabled = 'notif_system_enabled';
  static const String _keyLastNotifiedIdPrefix = 'last_notified_id_';

  static const String _fallbackTokenKey = 'fallback_access_token';
  static const String _fallbackRefreshTokenKey = 'fallback_refresh_token';

  // Tokens (with SharedPreferences fallback so sessions survive across app restarts even when Keychain/Keystore fails)
  static Future<void> saveTokens({required String token, required String refreshToken}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_fallbackTokenKey, token);
    await prefs.setString(_fallbackRefreshTokenKey, refreshToken);
    try {
      await _storage.write(key: _keyToken, value: token);
      await _storage.write(key: _keyRefreshToken, value: refreshToken);
    } catch (_) {
      // Fallback already persisted in SharedPreferences
    }
  }

  static Future<String?> getToken() async {
    try {
      final token = await _storage.read(key: _keyToken);
      if (token != null && token.isNotEmpty) return token;
    } catch (_) {
      // Fallback to SharedPreferences if secure storage fails on device
    }
    final prefs = await SharedPreferences.getInstance();
    final fallback = prefs.getString(_fallbackTokenKey);
    return (fallback != null && fallback.isNotEmpty) ? fallback : null;
  }

  static Future<String?> getRefreshToken() async {
    try {
      final refreshToken = await _storage.read(key: _keyRefreshToken);
      if (refreshToken != null && refreshToken.isNotEmpty) return refreshToken;
    } catch (_) {
      // Fallback to SharedPreferences if secure storage fails on device
    }
    final prefs = await SharedPreferences.getInstance();
    final fallback = prefs.getString(_fallbackRefreshTokenKey);
    return (fallback != null && fallback.isNotEmpty) ? fallback : null;
  }

  static Future<void> clearTokens() async {
    try {
      await _storage.delete(key: _keyToken);
      await _storage.delete(key: _keyRefreshToken);
    } catch (_) {}
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_fallbackTokenKey);
    await prefs.remove(_fallbackRefreshTokenKey);
  }

  // User
  static Future<void> saveUser(User user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyUser, jsonEncode(user.toJson()));
  }

  static Future<User?> getUser() async {
    final prefs = await SharedPreferences.getInstance();
    final str = prefs.getString(_keyUser);
    if (str == null) return null;
    try {
      return User.fromJson(jsonDecode(str));
    } catch (_) {
      return null;
    }
  }

  static Future<void> clearUser() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyUser);
  }

  // Locale
  static Future<void> saveLocale(String languageCode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyLocale, languageCode);
  }

  static Future<String> getLocale() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyLocale) ?? 'ar'; // Default Arabic
  }

  // Theme
  static Future<void> saveTheme(String theme) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyTheme, theme);
  }

  static Future<String> getTheme() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyTheme) ?? 'system';
  }

  // Onboarding
  static Future<void> setOnboardingCompleted() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyOnboarding, true);
  }

  static Future<bool> isOnboardingCompleted() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyOnboarding) ?? false;
  }

  // Base URL
  static Future<void> saveBaseUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyBaseUrl, ApiConfig.normalizeUrl(url));
  }

  static Future<String?> getBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_keyBaseUrl);
    if (saved == null || saved.trim().isEmpty) return null;
    // Ignore stale localhost/emulator URLs left over from dev builds
    if (ApiConfig.isLocalDevUrl(saved)) {
      await prefs.remove(_keyBaseUrl);
      return null;
    }
    return saved;
  }

  static Future<void> resetBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyBaseUrl);
    ApiConfig.resetToDefault();
  }

  // Notification Preferences (local cache for system reminder scheduling)
  static Future<void> saveNotificationPrefs({
    required bool remind3Days,
    required bool remind1Day,
    required bool remind3Hours,
    bool systemNotificationsEnabled = true,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyRemind3Days, remind3Days);
    await prefs.setBool(_keyRemind1Day, remind1Day);
    await prefs.setBool(_keyRemind3Hours, remind3Hours);
    await prefs.setBool(_keySystemNotifsEnabled, systemNotificationsEnabled);
  }

  static Future<Map<String, bool>> getNotificationPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'remind3Days': prefs.getBool(_keyRemind3Days) ?? true,
      'remind1Day': prefs.getBool(_keyRemind1Day) ?? true,
      'remind3Hours': prefs.getBool(_keyRemind3Hours) ?? true,
      'systemEnabled': prefs.getBool(_keySystemNotifsEnabled) ?? true,
    };
  }

  // Track last notification ID shown as an OS notification per user
  static Future<void> saveLastNotifiedId(int userId, int notificationId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('$_keyLastNotifiedIdPrefix$userId', notificationId);
  }

  static Future<int?> getLastNotifiedId(int userId) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt('$_keyLastNotifiedIdPrefix$userId');
  }
}
