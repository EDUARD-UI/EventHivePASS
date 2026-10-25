class ApiConstants {
  static const String baseUrl = 'https://eventhive-backend-p903.onrender.com';

  // Auth endpoints
  static const String login = '$baseUrl/api/auth/login';
  static const String me = '$baseUrl/api/auth/me';
  static const String refresh = '$baseUrl/api/auth/refresh';
  static const String logout = '$baseUrl/api/auth/logout';

  // Boletos / Check-in endpoints
  static String checkin(String codigoQr) =>
      '$baseUrl/api/boletos/checkin/${Uri.encodeComponent(codigoQr.trim())}';

  static String boletosCompra(int compraId) =>
      '$baseUrl/api/boletos/$compraId';
}
