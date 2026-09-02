import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class TokenStorageService {
  static const String _tokenKey = 'jwt_token';
  static const String _userKey = 'user_data';

  static String? _cachedToken;
  static Map<String, dynamic>? _cachedUserData;

  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _cachedToken = prefs.getString(_tokenKey);
    final userJsonStr = prefs.getString(_userKey);
    if (userJsonStr != null) {
      try {
        _cachedUserData = jsonDecode(userJsonStr) as Map<String, dynamic>;
      } catch (_) {}
    }
  }

  static bool get isLoggedIn => _cachedToken != null && _cachedToken!.isNotEmpty;

  static String? get userRole => _cachedUserData?['role']?.toString();

  static Future<void> saveToken(String token) async {
    _cachedToken = token;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
  }

  static Future<String?> getToken() async {
    if (_cachedToken != null) return _cachedToken;
    final prefs = await SharedPreferences.getInstance();
    _cachedToken = prefs.getString(_tokenKey);
    return _cachedToken;
  }

  static Future<void> clearToken() async {
    _cachedToken = null;
    _cachedUserData = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_userKey);
  }

  static Future<void> saveUserData(dynamic userData) async {
    final prefs = await SharedPreferences.getInstance();
    if (userData is Map<String, dynamic>) {
      _cachedUserData = userData;
      await prefs.setString(_userKey, jsonEncode(userData));
    } else if (userData is String) {
      try {
        _cachedUserData = jsonDecode(userData) as Map<String, dynamic>;
      } catch (_) {}
      await prefs.setString(_userKey, userData);
    }
  }

  static Future<Map<String, dynamic>?> getUserData() async {
    if (_cachedUserData != null) return _cachedUserData;
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_userKey);
    if (jsonStr != null) {
      try {
        _cachedUserData = jsonDecode(jsonStr) as Map<String, dynamic>;
        return _cachedUserData;
      } catch (_) {}
    }
    return null;
  }
}
