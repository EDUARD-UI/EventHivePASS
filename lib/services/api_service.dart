import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../core/constants/api_constants.dart';
import '../models/auth_models.dart';
import '../models/checkin_models.dart';
import 'auth_storage.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class ApiService {
  static const Duration timeoutDuration = Duration(seconds: 20);

  /// Autentica al usuario en el backend de EventHive
  static Future<LoginResponseData> login(String correo, String clave) async {
    try {
      final uri = Uri.parse(ApiConstants.login);
      final response = await http
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(LoginRequest(correo: correo, clave: clave).toJson()),
          )
          .timeout(timeoutDuration);

      final Map<String, dynamic> body = jsonDecode(utf8.decode(response.bodyBytes));

      final bool isSuccess = body['success'] == true;
      final String mensaje = body['mensaje'] ?? 'Error desconocido';

      if (response.statusCode >= 200 && response.statusCode < 300 && isSuccess) {
        if (body['data'] != null) {
          final loginData = LoginResponseData.fromJson(body['data']);
          await AuthStorage.saveSession(loginData);
          // Opcionalmente consultamos /me para obtener el nombre completo
          try {
            final me = await getMe(token: loginData.accessToken);
            if (me != null && me.nombre.isNotEmpty) {
              await AuthStorage.saveUserName(me.nombre);
            }
          } catch (_) {}
          return loginData;
        } else {
          throw ApiException('Respuesta de autenticación incompleta');
        }
      } else {
        throw ApiException(mensaje, statusCode: response.statusCode);
      }
    } on SocketException {
      throw ApiException('No se pudo conectar con el servidor. Revisa tu conexión a internet.');
    } on TimeoutException {
      throw ApiException('El servidor tardó demasiado en responder. Intenta de nuevo.');
    } on FormatException {
      throw ApiException('Respuesta inesperada del servidor.');
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(e.toString());
    }
  }

  /// Realiza la validación y check-in del boleto mediante su código QR
  static Future<CheckinResult> checkin(String codigoQr) async {
    final cleanQr = codigoQr.trim();
    if (cleanQr.isEmpty) {
      return CheckinResult(
        isSuccess: false,
        message: 'El código QR está vacío',
        qrCode: codigoQr,
        timestamp: DateTime.now(),
      );
    }

    final token = await AuthStorage.getToken();
    if (token == null || token.isEmpty) {
      throw ApiException('Sesión no encontrada. Por favor inicia sesión nuevamente.', statusCode: 401);
    }

    try {
      final uri = Uri.parse(ApiConstants.checkin(cleanQr));
      final response = await http
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(timeoutDuration);

      Map<String, dynamic> body = {};
      try {
        body = jsonDecode(utf8.decode(response.bodyBytes));
      } catch (_) {
        body = {'mensaje': response.body};
      }

      final bool isSuccess = body['success'] == true;
      final String mensaje = body['mensaje'] ?? (isSuccess ? 'Boleto válido' : 'Boleto rechazado');

      String? localidad;
      String? evento;
      String? nombreComprador;

      // Intentar extraer datos del boleto desde la respuesta
      if (body['data'] != null && body['data'] is Map<String, dynamic>) {
        final data = body['data'] as Map<String, dynamic>;

        // Localidad
        if (data['localidad'] is Map) {
          localidad = data['localidad']['nombre']?.toString();
        } else if (data['localidad'] != null) {
          localidad = data['localidad']?.toString();
        } else if (data['localidadNombre'] != null) {
          localidad = data['localidadNombre']?.toString();
        }

        // Evento
        if (data['evento'] is Map) {
          evento = data['evento']['titulo']?.toString() ?? data['evento']['nombre']?.toString();
        } else if (data['evento'] != null) {
          evento = data['evento']?.toString();
        } else if (data['eventoTitulo'] != null) {
          evento = data['eventoTitulo']?.toString();
        }

        // Comprador
        if (data['usuario'] is Map) {
          nombreComprador = data['usuario']['nombre']?.toString();
        } else if (data['cliente'] is Map) {
          nombreComprador = data['cliente']['nombre']?.toString();
        } else if (data['comprador'] != null) {
          nombreComprador = data['comprador']?.toString();
        }
      }

      // Si el QR viene en formato JSON o con metadatos embebidos
      if (localidad == null && cleanQr.startsWith('{') && cleanQr.endsWith('}')) {
        try {
          final qrJson = jsonDecode(cleanQr);
          if (qrJson is Map) {
            localidad ??= qrJson['localidad']?.toString() ?? qrJson['localidadNombre']?.toString();
            evento ??= qrJson['evento']?.toString() ?? qrJson['eventoTitulo']?.toString();
            nombreComprador ??= qrJson['nombre']?.toString() ?? qrJson['comprador']?.toString();
          }
        } catch (_) {}
      }

      // Si el backend no envía localidad pero el tiquete es válido, asignar por defecto 'General'
      if (isSuccess && (localidad == null || localidad.isEmpty)) {
        localidad = 'General';
      }

      return CheckinResult(
        isSuccess: (response.statusCode >= 200 && response.statusCode < 300) && isSuccess,
        message: mensaje,
        qrCode: cleanQr,
        timestamp: DateTime.now(),
        statusCode: response.statusCode,
        localidad: localidad,
        evento: evento,
        nombreComprador: nombreComprador,
      );
    } on SocketException {
      return CheckinResult(
        isSuccess: false,
        message: 'Sin conexión al servidor para validar el boleto',
        qrCode: cleanQr,
        timestamp: DateTime.now(),
      );
    } on TimeoutException {
      return CheckinResult(
        isSuccess: false,
        message: 'Tiempo de espera agotado al validar',
        qrCode: cleanQr,
        timestamp: DateTime.now(),
      );
    } catch (e) {
      return CheckinResult(
        isSuccess: false,
        message: e.toString(),
        qrCode: cleanQr,
        timestamp: DateTime.now(),
      );
    }
  }

  /// Obtiene los datos del usuario autenticado
  static Future<UserSession?> getMe({String? token}) async {
    final authToken = token ?? await AuthStorage.getToken();
    if (authToken == null || authToken.isEmpty) return null;

    try {
      final uri = Uri.parse(ApiConstants.me);
      final response = await http.get(
        uri,
        headers: {
          'Authorization': 'Bearer $authToken',
        },
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final body = jsonDecode(utf8.decode(response.bodyBytes));
        if (body['success'] == true && body['data'] != null) {
          return UserSession.fromJson(body['data']);
        }
      }
    } catch (_) {
      // Ignorar error secundario
    }
    return null;
  }

  /// Cierra la sesión en el servidor y limpia almacenamiento local
  static Future<void> logout() async {
    try {
      final token = await AuthStorage.getToken();
      if (token != null && token.isNotEmpty) {
        final uri = Uri.parse(ApiConstants.logout);
        await http.post(
          uri,
          headers: {'Authorization': 'Bearer $token'},
        ).timeout(const Duration(seconds: 5));
      }
    } catch (_) {
      // Proceder con limpieza local aún si la llamada falla
    } finally {
      await AuthStorage.clearSession();
    }
  }
}
