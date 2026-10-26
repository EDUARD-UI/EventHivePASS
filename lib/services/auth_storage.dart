import 'package:shared_preferences/shared_preferences.dart';
import '../models/auth_models.dart';

class AuthStorage {
  static const String _keyToken = 'auth_access_token';
  static const String _keyRefreshToken = 'auth_refresh_token';
  static const String _keyEmail = 'auth_user_email';
  static const String _keyRole = 'auth_user_role';
  static const String _keyUserId = 'auth_user_id';
  static const String _keyUserName = 'auth_user_name';

  static Future<void> saveSession(LoginResponseData data) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyToken, data.accessToken);
    await prefs.setString(_keyRefreshToken, data.refreshToken);
    await prefs.setString(_keyEmail, data.correo);
    await prefs.setString(_keyRole, data.rol);
    await prefs.setInt(_keyUserId, data.id);
  }

  static Future<void> saveUserName(String name) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyUserName, name);
  }

  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyToken);
  }

  static Future<String?> getEmail() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyEmail);
  }

  static Future<String?> getRole() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyRole);
  }

  static Future<String?> getUserName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyUserName);
  }

  static Future<bool> hasValidSession() async {
    final token = await getToken();
    if (token == null || token.isEmpty) return false;
    final role = (await getRole() ?? '').toUpperCase().replaceAll('ROLE_', '').trim();
    return role == 'REPRESENTANTE' || role == 'OPERADOR';
  }

  static Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyToken);
    await prefs.remove(_keyRefreshToken);
    await prefs.remove(_keyEmail);
    await prefs.remove(_keyRole);
    await prefs.remove(_keyUserId);
    await prefs.remove(_keyUserName);
  }
}
