import 'package:shared_preferences/shared_preferences.dart';
import '../models/auth_models.dart';

class AuthStorage {
  static const String _keyToken = 'auth_access_token';
  static const String _keyRefreshToken = 'auth_refresh_token';
  static const String _keyEmail = 'auth_user_email';
  static const String _keyRole = 'auth_user_role';
  static const String _keyUserId = 'auth_user_id';
  static const String _keyUserName = 'auth_user_name';
  static const String _keyUserPhone = 'auth_user_phone';
  static const String _keyUserAvatar = 'auth_user_avatar';
  static const String _keyUserOrg = 'auth_user_org';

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

  static Future<void> saveUserPhone(String phone) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyUserPhone, phone);
  }

  static Future<void> saveUserAvatar(String url) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyUserAvatar, url);
  }

  static Future<void> saveUserOrg(String org) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyUserOrg, org);
  }

  static Future<void> saveProfile(UserSession profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyUserId, profile.id);
    await prefs.setString(_keyUserName, profile.nombre);
    await prefs.setString(_keyEmail, profile.correo);
    if (profile.telefono != null) {
      await prefs.setString(_keyUserPhone, profile.telefono!);
    }
    final avatar = profile.displayAvatarUrl;
    if (avatar.isNotEmpty) {
      await prefs.setString(_keyUserAvatar, avatar);
    }
    if (profile.rolNombre.isNotEmpty) {
      await prefs.setString(_keyRole, profile.rolNombre);
    }
    if (profile.organizacionNombre != null && profile.organizacionNombre!.isNotEmpty) {
      await prefs.setString(_keyUserOrg, profile.organizacionNombre!);
    }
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

  static Future<String?> getUserPhone() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyUserPhone);
  }

  static Future<String?> getUserAvatar() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyUserAvatar);
  }

  static Future<String?> getUserOrg() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyUserOrg);
  }

  static Future<UserSession?> getCachedProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getInt(_keyUserId) ?? 0;
    final email = prefs.getString(_keyEmail) ?? '';
    final name = prefs.getString(_keyUserName) ?? '';
    final role = prefs.getString(_keyRole) ?? '';
    final phone = prefs.getString(_keyUserPhone);
    final avatar = prefs.getString(_keyUserAvatar);
    final org = prefs.getString(_keyUserOrg);

    if (email.isEmpty && name.isEmpty) return null;

    return UserSession(
      id: id,
      nombre: name,
      correo: email,
      telefono: phone,
      imagenPerfil: avatar,
      urlImagenPerfil: avatar,
      rolNombre: role,
      organizacionNombre: org,
    );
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
    await prefs.remove(_keyUserPhone);
    await prefs.remove(_keyUserAvatar);
    await prefs.remove(_keyUserOrg);
  }
}
