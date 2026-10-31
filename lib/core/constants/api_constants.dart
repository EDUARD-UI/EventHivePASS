class ApiConstants {
  static const String baseUrl = 'https://eventhive-bggyerbvhwa6akbq.brazilsouth-01.azurewebsites.net';

  // Auth endpoints
  static const String login = '$baseUrl/api/auth/login';
  static const String me = '$baseUrl/api/auth/me';
  static const String refresh = '$baseUrl/api/auth/refresh';
  static const String logout = '$baseUrl/api/auth/logout';

  // Profile endpoints
  static const String perfil = '$baseUrl/api/usuarios/perfil';
  static const String perfilImagen = '$baseUrl/api/usuarios/perfil/imagen';

  // Boletos / Check-in endpoints
  static String checkin(String codigoQr) =>
      '$baseUrl/api/boletos/checkin/${Uri.encodeComponent(codigoQr.trim())}';

  static String boletosCompra(int compraId) =>
      '$baseUrl/api/boletos/$compraId';
}
