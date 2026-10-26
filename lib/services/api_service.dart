import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../core/constants/api_constants.dart';
import '../core/exceptions/app_exceptions.dart';
import '../models/auth_models.dart';
import '../models/checkin_models.dart';
import 'auth_storage.dart';

export '../core/exceptions/app_exceptions.dart';

class ApiService {
  static const Duration timeoutDuration = Duration(seconds: 20);

  /// Decodifica el payload de un JWT de forma segura sin librerías externas
  static Map<String, dynamic> decodeJwtPayload(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return {};
      final payload = parts[1];
      final normalized = base64Url.normalize(payload);
      final decodedBytes = base64Url.decode(normalized);
      final jsonString = utf8.decode(decodedBytes);
      return jsonDecode(jsonString) as Map<String, dynamic>;
    } catch (_) {
      return {};
    }
  }

  /// Extrae permisos recursivamente desde mapas, listas o strings
  static void _collectPermissions(dynamic source, Set<String> permisos) {
    if (source == null) return;
    if (source is Map<String, dynamic>) {
      for (final key in ['permisosEvento', 'permisos', 'permissions', 'authorities', 'roles', 'scope']) {
        if (source.containsKey(key)) {
          _collectPermissions(source[key], permisos);
        }
      }
    } else if (source is List) {
      for (final item in source) {
        if (item is String) {
          permisos.add(item.trim());
        } else if (item is Map) {
          if (item['authority'] != null) permisos.add(item['authority'].toString().trim());
          if (item['nombre'] != null) permisos.add(item['nombre'].toString().trim());
        }
      }
    } else if (source is String) {
      if (source.contains(' ') || source.contains(',')) {
        for (final s in source.split(RegExp(r'[,\s]+'))) {
          if (s.trim().isNotEmpty) permisos.add(s.trim());
        }
      } else if (source.trim().isNotEmpty) {
        permisos.add(source.trim());
      }
    }
  }

  /// Autentica al usuario en el backend de EventHive
  static Future<LoginResponseData> login(String correo, String clave) async {
    final cleanEmail = correo.trim();
    if (cleanEmail.isEmpty || clave.isEmpty) {
      throw InvalidCredentialsException('Por favor, ingresa tu correo y contraseña.');
    }

    try {
      final uri = Uri.parse(ApiConstants.login);
      final response = await http
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(LoginRequest(correo: cleanEmail, clave: clave).toJson()),
          )
          .timeout(timeoutDuration);

      Map<String, dynamic> body = {};
      try {
        body = jsonDecode(utf8.decode(response.bodyBytes));
      } catch (_) {
        // En caso de que el servidor devuelva HTML u otro formato de error
      }

      final bool isSuccess = body['success'] == true;
      final String mensaje = (body['mensaje'] ?? body['message'] ?? body['error'] ?? '').toString();

      // Validación de respuestas fallidas
      if (response.statusCode < 200 || response.statusCode >= 300 || !isSuccess) {
        final lowerMsg = mensaje.toLowerCase();

        // 401 o mensajes típicos de credenciales incorrectas
        if (response.statusCode == 401 ||
            response.statusCode == 400 ||
            lowerMsg.contains('credencial') ||
            lowerMsg.contains('bad credentials') ||
            lowerMsg.contains('contraseña') ||
            lowerMsg.contains('clave') ||
            lowerMsg.contains('usuario no encontrado') ||
            lowerMsg.contains('no existe')) {
          throw InvalidCredentialsException(
            mensaje.isNotEmpty
                ? mensaje
                : 'El correo electrónico o la contraseña ingresados son incorrectos.',
          );
        }

        // 403 Forbidden o cuenta inactiva
        if (response.statusCode == 403 ||
            lowerMsg.contains('inactiv') ||
            lowerMsg.contains('deshabilitad') ||
            lowerMsg.contains('bloquead') ||
            lowerMsg.contains('suspendid')) {
          throw AccountDisabledException(
            mensaje.isNotEmpty ? mensaje : 'Tu cuenta no tiene autorización o se encuentra inactiva.',
          );
        }

        // Error 500 u otros
        throw ApiException(
          mensaje.isNotEmpty ? mensaje : 'Error de respuesta del servidor (${response.statusCode})',
          statusCode: response.statusCode,
        );
      }

      // Respuesta exitosa del backend
      if (body['data'] == null) {
        throw ApiException('Respuesta de autenticación incompleta del servidor.');
      }

      final loginData = LoginResponseData.fromJson(body['data']);

      // Consultar /me para obtener datos extendidos y rol confirmado
      UserSession? me;
      try {
        me = await getMe(token: loginData.accessToken);
      } catch (_) {}

      // Normalizar nombre de rol (eliminar prefijo ROLE_ si viene)
      final rawRole = (me?.rolNombre.isNotEmpty == true
              ? me!.rolNombre
              : loginData.rol)
          .trim();
      final normalizedRole = rawRole.toUpperCase().replaceAll('ROLE_', '').trim();

      // REGLA DE NEGOCIO OBLIGATORIA:
      // Solo REPRESENTANTE y OPERADOR pueden acceder a EventhivePASS
      final bool isRepresentante = normalizedRole == 'REPRESENTANTE';
      final bool isOperador = normalizedRole == 'OPERADOR';

      if (!isRepresentante && !isOperador) {
        throw UnauthorizedRoleException(
          role: rawRole.isNotEmpty ? rawRole : 'Sin rol asignado',
          message: 'Esta aplicación es de uso exclusivo para Representantes y Operadores con permiso de check-in. Tu rol ($rawRole) no tiene autorización para acceder.',
        );
      }

      // Si es OPERADOR, verificar que cuente con permiso de CHECK_IN
      if (isOperador) {
        final Set<String> permisos = {};
        _collectPermissions(body['data'], permisos);

        final jwtPayload = decodeJwtPayload(loginData.accessToken);
        _collectPermissions(jwtPayload, permisos);

        final bool hasCheckin = permisos.any((p) {
          final cleanP = p.toUpperCase().replaceAll('-', '_').replaceAll(' ', '_');
          return cleanP == 'CHECK_IN' || cleanP == 'CHECKIN' || cleanP.contains('CHECK');
        });

        // Si la lista de permisos está presente y NO incluye CHECK_IN, denegar acceso
        if (permisos.isNotEmpty && !hasCheckin) {
          throw NoCheckinPermissionException(
            'Tu cuenta de operador no cuenta con el permiso requerido de "CHECK_IN" para validar boletos.',
          );
        }
      }

      // Guardar sesión solo si todas las autorizaciones fueron superadas
      await AuthStorage.saveSession(loginData);
      if (me != null && me.nombre.isNotEmpty) {
        await AuthStorage.saveUserName(me.nombre);
      }

      return loginData;
    } on SocketException {
      throw NoInternetException();
    } on TimeoutException {
      throw ServerTimeoutException();
    } on FormatException {
      throw ApiException('Respuesta inesperada en formato del servidor.');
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
