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
      for (final key in [
        'permisosEvento',
        'permisos',
        'permissions',
        'authorities',
        'roles',
        'scope',
      ]) {
        if (source.containsKey(key)) {
          _collectPermissions(source[key], permisos);
        }
      }
    } else if (source is List) {
      for (final item in source) {
        if (item is String) {
          permisos.add(item.trim());
        } else if (item is Map) {
          if (item['authority'] != null) {
            permisos.add(item['authority'].toString().trim());
          }
          if (item['nombre'] != null) {
            permisos.add(item['nombre'].toString().trim());
          }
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

  /// Transforma cualquier error técnico o de backend en un mensaje claro, amigable y comprensible,
  /// sin mencionar códigos numéricos ni tecnicismos de servidor.
  static String friendlyErrorMessage(String rawMessage, {String? defaultMsg}) {
    final lower = rawMessage.toLowerCase().trim();
    final normalized = lower
        .replaceAll(_httpStatusCodePattern, '')
        .replaceAll(RegExp(r'[^a-záéíóúñ]+'), ' ')
        .trim();

    if (normalized.isEmpty ||
        const {
          'bad request',
          'bad gateway',
          'error',
          'forbidden',
          'gateway timeout',
          'internal server error',
          'not found',
          'request failed',
          'request timeout',
          'service unavailable',
          'unauthorized',
          'validation failed',
          'invalid request',
          'malformed request',
          'syntax error',
          'error interno',
          'error del servidor',
          'error de servidor',
        }.contains(normalized) ||
        lower.contains('cuerpo de la petición')) {
      return defaultMsg ??
          'Ocurrió un inconveniente al procesar la solicitud. Por favor, intenta de nuevo en unos momentos.';
    }

    if (lower.contains('telefono') || lower.contains('teléfono') || lower.contains('phone')) {
      return 'Por favor, ingresa un número de teléfono válido.';
    }

    if (lower.contains('nombre') || lower.contains('name')) {
      return 'Por favor, ingresa un nombre válido.';
    }

    if (lower.contains('imagen') ||
        lower.contains('archivo') ||
        lower.contains('file') ||
        lower.contains('multipart') ||
        lower.contains('format')) {
      return 'La imagen seleccionada no es compatible o es muy pesada. Por favor, elige una imagen JPG o PNG.';
    }

    if (lower.contains('correo') || lower.contains('email')) {
      return 'Por favor, ingresa un correo electrónico válido.';
    }

    if (lower.contains('clave') || lower.contains('password') || lower.contains('contraseña') || lower.contains('credencial')) {
      return 'El correo electrónico o la contraseña ingresados no son correctos.';
    }

    final clean = rawMessage
        .replaceAll(_httpStatusCodePattern, '')
        .replaceAll(RegExp(r'[\(\)]'), '')
        .replaceFirst(
          RegExp(r'^\s*(?:http|error|status|código)\s*[:\-]\s*', caseSensitive: false),
          '',
        )
        .replaceFirst(RegExp(r'^\s*[:\-]\s*'), '')
        .replaceAll(RegExp(r'\s+([:,.])'), r'$1')
        .trim();

    return clean.isNotEmpty ? clean : (defaultMsg ?? 'Ocurrió un inconveniente. Por favor, intenta de nuevo.');
  }

  /// Conserva los mensajes útiles del backend y traduce solo respuestas HTTP genéricas.
  static String friendlyHttpErrorMessage(
    int statusCode,
    String serverMessage, {
    String? defaultMsg,
  }) {
    final normalized = serverMessage
        .toLowerCase()
        .replaceAll(_httpStatusCodePattern, '')
        .replaceAll(RegExp(r'[^a-záéíóúñ]+'), ' ')
        .trim();
    const genericMessages = {
      '',
      'bad request',
      'bad gateway',
      'error',
      'forbidden',
      'gateway timeout',
      'internal server error',
      'not found',
      'request failed',
      'request timeout',
      'service unavailable',
      'unauthorized',
      'validation failed',
      'invalid request',
      'malformed request',
      'syntax error',
    };

    if (!genericMessages.contains(normalized) &&
        !normalized.contains('error interno') &&
        !normalized.contains('error del servidor') &&
        !normalized.contains('error de servidor')) {
      return friendlyErrorMessage(serverMessage, defaultMsg: defaultMsg);
    }

    switch (statusCode) {
      case 400:
        return defaultMsg ??
            'No se pudo procesar la solicitud. Verifica los datos e inténtalo de nuevo.';
      case 401:
        return 'Tu sesión ha expirado. Inicia sesión nuevamente.';
      case 403:
        return defaultMsg ?? 'No tienes permiso para realizar esta acción.';
      case 404:
        return 'No se encontró la información solicitada.';
      case 408:
      case 504:
        return 'La respuesta tardó más de lo esperado. Intenta de nuevo en unos momentos.';
      case 409:
        return 'Esta acción no se pudo completar porque la información cambió. Actualiza e inténtalo de nuevo.';
      case 422:
        return 'No se pudo procesar la información enviada. Verifica los datos e inténtalo de nuevo.';
      case 429:
        return 'Se realizaron demasiadas solicitudes. Espera un momento e inténtalo de nuevo.';
      default:
        if (statusCode >= 500) {
          return 'El servicio no está disponible en este momento. Intenta de nuevo más tarde.';
        }
        return defaultMsg ??
            'Ocurrió un inconveniente al procesar la solicitud. Intenta de nuevo.';
    }
  }

  /// Alias de compatibilidad
  static String friendlyBadRequestMessage(String serverMessage, {String? defaultMsg}) {
    return friendlyErrorMessage(serverMessage, defaultMsg: defaultMsg);
  }

  static final RegExp _httpStatusCodePattern = RegExp(
    r'\b[45]\d{2}\b',
    caseSensitive: false,
  );

  /// Autentica al usuario en el backend de EventHive
  static Future<LoginResponseData> login(String correo, String clave) async {
    final cleanEmail = correo.trim();
    if (cleanEmail.isEmpty || clave.isEmpty) {
      throw InvalidCredentialsException(
        'Por favor, ingresa tu correo y contraseña.',
      );
    }

    try {
      final uri = Uri.parse(ApiConstants.login);
      final response = await http
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(
              LoginRequest(correo: cleanEmail, clave: clave).toJson(),
            ),
          )
          .timeout(timeoutDuration);

      Map<String, dynamic> body = {};
      try {
        body = jsonDecode(utf8.decode(response.bodyBytes));
      } catch (_) {}

      final bool isSuccess = body['success'] == true;
      final String mensaje =
          (body['mensaje'] ?? body['message'] ?? body['error'] ?? '')
              .toString();

      if (response.statusCode < 200 ||
          response.statusCode >= 300 ||
          !isSuccess) {
        final lowerMsg = mensaje.toLowerCase();

        // Credenciales incorrectas
        if (response.statusCode == 401 ||
            (response.statusCode == 400 &&
                (lowerMsg.contains('credencial') ||
                    lowerMsg.contains('bad credentials') ||
                    lowerMsg.contains('contraseña') ||
                    lowerMsg.contains('clave') ||
                    lowerMsg.contains('usuario no encontrado') ||
                    lowerMsg.contains('no existe')))) {
          throw InvalidCredentialsException(
            friendlyErrorMessage(
              mensaje,
              defaultMsg: 'El correo electrónico o la contraseña ingresados no son correctos.',
            ),
          );
        }

        // Datos con formato inválido
        if (response.statusCode == 400) {
          throw BadRequestException(
            friendlyHttpErrorMessage(
              response.statusCode,
              mensaje,
              defaultMsg:
                  'Por favor verifica los datos ingresados e intenta de nuevo.',
            ),
          );
        }

        // Cuenta inactiva o sin permisos
        if (response.statusCode == 403 ||
            lowerMsg.contains('inactiv') ||
            lowerMsg.contains('deshabilitad') ||
            lowerMsg.contains('bloquead') ||
            lowerMsg.contains('suspendid')) {
          throw AccountDisabledException(
            friendlyHttpErrorMessage(
              response.statusCode,
              mensaje,
              defaultMsg: 'Tu cuenta no tiene autorización o se encuentra inactiva.',
            ),
          );
        }

        // Cualquier otro error
        throw ApiException(
          friendlyHttpErrorMessage(
            response.statusCode,
            mensaje,
            defaultMsg: 'No fue posible iniciar sesión. Por favor, intenta de nuevo.',
          ),
          statusCode: response.statusCode,
        );
      }

      if (body['data'] == null) {
        throw ApiException(
          'No se pudo completar el inicio de sesión. Por favor, intenta nuevamente.',
        );
      }

      final loginData = LoginResponseData.fromJson(body['data']);

      // Consultar perfil para obtener datos extendidos y rol confirmado
      UserSession? me;
      try {
        me = await getMe(token: loginData.accessToken);
      } catch (_) {}

      final rawRole =
          (me?.rolNombre.isNotEmpty == true ? me!.rolNombre : loginData.rol)
              .trim();
      final normalizedRole = rawRole
          .toUpperCase()
          .replaceAll('ROLE_', '')
          .trim();

      // REGLA DE NEGOCIO OBLIGATORIA: Solo REPRESENTANTE y OPERADOR
      final bool isRepresentante = normalizedRole == 'REPRESENTANTE';
      final bool isOperador = normalizedRole == 'OPERADOR';

      if (!isRepresentante && !isOperador) {
        throw UnauthorizedRoleException(
          role: rawRole.isNotEmpty ? rawRole : 'Sin rol asignado',
          message:
              'Esta aplicación es de uso exclusivo para Representantes y Operadores con permiso de check-in.',
        );
      }

      if (isOperador) {
        final Set<String> permisos = {};
        _collectPermissions(body['data'], permisos);

        final jwtPayload = decodeJwtPayload(loginData.accessToken);
        _collectPermissions(jwtPayload, permisos);

        final bool hasCheckin = permisos.any((p) {
          final cleanP = p
              .toUpperCase()
              .replaceAll('-', '_')
              .replaceAll(' ', '_');
          return cleanP == 'CHECK_IN' ||
              cleanP == 'CHECKIN' ||
              cleanP.contains('CHECK');
        });

        if (permisos.isNotEmpty && !hasCheckin) {
          throw NoCheckinPermissionException(
            'Tu cuenta de operador no cuenta con el permiso requerido para validar boletos.',
          );
        }
      }

      await AuthStorage.saveSession(loginData);
      if (me != null) {
        await AuthStorage.saveProfile(me);
      }

      return loginData;
    } on SocketException {
      throw NoInternetException();
    } on TimeoutException {
      throw ServerTimeoutException();
    } on FormatException {
      throw ApiException('Ocurrió un inconveniente al procesar la respuesta. Intenta de nuevo.');
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(friendlyErrorMessage(e.toString()));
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
      throw ApiException(
        'Tu sesión ha expirado. Por favor, inicia sesión nuevamente.',
        statusCode: 401,
      );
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
      final String serverMessage =
          (body['mensaje'] ?? body['message'] ?? body['error'] ?? '').toString();

      final String mensaje = (response.statusCode >= 200 && response.statusCode < 300 && isSuccess)
          ? (serverMessage.isEmpty ? 'Boleto válido' : serverMessage)
          : _friendlyCheckinMessage(serverMessage, response.statusCode);

      String? localidad;
      String? evento;
      String? nombreComprador;

      if (body['data'] != null && body['data'] is Map<String, dynamic>) {
        final data = body['data'] as Map<String, dynamic>;

        if (data['localidad'] is Map) {
          localidad = data['localidad']['nombre']?.toString();
        } else if (data['localidad'] != null) {
          localidad = data['localidad']?.toString();
        } else if (data['localidadNombre'] != null) {
          localidad = data['localidadNombre']?.toString();
        }

        if (data['evento'] is Map) {
          evento =
              data['evento']['titulo']?.toString() ??
              data['evento']['nombre']?.toString();
        } else if (data['evento'] != null) {
          evento = data['evento']?.toString();
        } else if (data['eventoTitulo'] != null) {
          evento = data['eventoTitulo']?.toString();
        }

        if (data['usuario'] is Map) {
          nombreComprador = data['usuario']['nombre']?.toString();
        } else if (data['cliente'] is Map) {
          nombreComprador = data['cliente']['nombre']?.toString();
        } else if (data['comprador'] != null) {
          nombreComprador = data['comprador']?.toString();
        }
      }

      if (localidad == null &&
          cleanQr.startsWith('{') &&
          cleanQr.endsWith('}')) {
        try {
          final qrJson = jsonDecode(cleanQr);
          if (qrJson is Map) {
            localidad ??=
                qrJson['localidad']?.toString() ??
                qrJson['localidadNombre']?.toString();
            evento ??=
                qrJson['evento']?.toString() ??
                qrJson['eventoTitulo']?.toString();
            nombreComprador ??=
                qrJson['nombre']?.toString() ?? qrJson['comprador']?.toString();
          }
        } catch (_) {}
      }

      if (isSuccess && (localidad == null || localidad.isEmpty)) {
        localidad = 'General';
      }

      return CheckinResult(
        isSuccess:
            (response.statusCode >= 200 && response.statusCode < 300) &&
            isSuccess,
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
        message: 'No se pudo conectar a internet para validar el boleto',
        qrCode: cleanQr,
        timestamp: DateTime.now(),
      );
    } on TimeoutException {
      return CheckinResult(
        isSuccess: false,
        message: 'Tiempo de espera agotado al validar. Intenta nuevamente.',
        qrCode: cleanQr,
        timestamp: DateTime.now(),
      );
    } catch (e) {
      return CheckinResult(
        isSuccess: false,
        message: friendlyErrorMessage(e.toString(), defaultMsg: 'No se pudo validar el boleto.'),
        qrCode: cleanQr,
        timestamp: DateTime.now(),
      );
    }
  }

  static String _friendlyCheckinMessage(String serverMessage, int statusCode) {
    final message = serverMessage.toLowerCase();
    if (message.contains('permiso') ||
        message.contains('autoriz') ||
        message.contains('propietario') ||
        message.contains('dueño') ||
        message.contains('dueno')) {
      return friendlyErrorMessage(serverMessage);
    }
    if (message.contains('ya fue') ||
        message.contains('utilizado') ||
        message.contains('usado') ||
        message.contains('registrado')) {
      return 'Este boleto ya fue utilizado.';
    }
    if (message.contains('no encontrado') ||
        message.contains('inválido') ||
        message.contains('invalido') ||
        message.contains('inexistente')) {
      return serverMessage.isEmpty
          ? 'El boleto no es válido o no se encuentra registrado.'
          : friendlyErrorMessage(serverMessage);
    }
    if (message.contains('evento') || message.contains('pertenece')) {
      return 'Este boleto no corresponde a este evento.';
    }
    return friendlyHttpErrorMessage(
      statusCode,
      serverMessage,
      defaultMsg: statusCode == 403
          ? null
          : 'No se pudo validar el boleto. Por favor, verifica el código e intenta de nuevo.',
    );
  }

  /// Obtiene los datos del perfil del usuario autenticado
  static Future<UserSession> getProfile({String? token}) async {
    final authToken = token ?? await AuthStorage.getToken();
    if (authToken == null || authToken.isEmpty) {
      throw ApiException('Tu sesión ha expirado. Inicia sesión nuevamente.', statusCode: 401);
    }

    try {
      final uriPerfil = Uri.parse(ApiConstants.perfil);
      final response = await http
          .get(uriPerfil, headers: {'Authorization': 'Bearer $authToken'})
          .timeout(const Duration(seconds: 12));

      if (response.statusCode == 200) {
        final body = jsonDecode(utf8.decode(response.bodyBytes));
        if (body['success'] == true && body['data'] != null) {
          final profile = UserSession.fromJson(body['data']);
          await AuthStorage.saveProfile(profile);
          return profile;
        }
      }
    } catch (_) {}

    final me = await getMe(token: authToken);
    if (me != null) {
      await AuthStorage.saveProfile(me);
      return me;
    }

    final cached = await AuthStorage.getCachedProfile();
    if (cached != null) return cached;

    throw ApiException('No se pudo cargar la información del perfil. Intenta de nuevo.');
  }

  /// Actualiza los datos de texto del perfil (nombre y teléfono)
  static Future<UserSession> updateProfile({
    required String nombre,
    String? telefono,
  }) async {
    final cleanName = nombre.trim();
    if (cleanName.isEmpty) {
      throw BadRequestException('Por favor, ingresa tu nombre completo.');
    }

    final token = await AuthStorage.getToken();
    if (token == null || token.isEmpty) {
      throw ApiException('Tu sesión ha expirado. Inicia sesión nuevamente.', statusCode: 401);
    }

    try {
      final uri = Uri.parse(ApiConstants.perfil);
      final payload = {
        'nombre': cleanName,
        if (telefono != null && telefono.trim().isNotEmpty)
          'telefono': telefono.trim(),
      };

      final response = await http
          .put(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode(payload),
          )
          .timeout(timeoutDuration);

      Map<String, dynamic> body = {};
      try {
        body = jsonDecode(utf8.decode(response.bodyBytes));
      } catch (_) {}

      final String serverMessage =
          (body['mensaje'] ?? body['message'] ?? body['error'] ?? '').toString();

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw BadRequestException(
          friendlyHttpErrorMessage(
            response.statusCode,
            serverMessage,
            defaultMsg: response.statusCode == 403
                ? null
                : 'No se pudieron guardar los cambios. Por favor revisa la información e intenta de nuevo.',
          ),
        );
      }

      UserSession updatedProfile;
      if (body['data'] != null && body['data'] is Map<String, dynamic>) {
        updatedProfile = UserSession.fromJson(body['data']);
      } else {
        final current = await AuthStorage.getCachedProfile();
        updatedProfile = (current ??
                UserSession(
                  id: 0,
                  nombre: cleanName,
                  correo: await AuthStorage.getEmail() ?? '',
                  rolNombre: await AuthStorage.getRole() ?? '',
                ))
            .copyWith(
          nombre: cleanName,
          telefono: telefono?.trim(),
        );
      }

      await AuthStorage.saveProfile(updatedProfile);
      return updatedProfile;
    } on SocketException {
      throw NoInternetException();
    } on TimeoutException {
      throw ServerTimeoutException();
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(friendlyErrorMessage(e.toString()));
    }
  }

  /// Sube y actualiza la foto de perfil del usuario
  static Future<UserSession> uploadProfileImage(File imageFile) async {
    if (!await imageFile.exists()) {
      throw BadRequestException('El archivo de imagen no se encuentra disponible.');
    }

    final fileSize = await imageFile.length();
    if (fileSize > 5 * 1024 * 1024) {
      throw BadRequestException(
        'La imagen es muy pesada. Por favor, selecciona una imagen menor a 5 MB.',
      );
    }

    final token = await AuthStorage.getToken();
    if (token == null || token.isEmpty) {
      throw ApiException('Tu sesión ha expirado. Inicia sesión nuevamente.', statusCode: 401);
    }

    try {
      final uri = Uri.parse(ApiConstants.perfilImagen);
      final request = http.MultipartRequest('PUT', uri);
      request.headers['Authorization'] = 'Bearer $token';

      final fileName = imageFile.path.split(Platform.pathSeparator).last;
      request.files.add(
        await http.MultipartFile.fromPath(
          'imagen',
          imageFile.path,
          filename: fileName,
        ),
      );

      final streamedResponse = await request.send().timeout(const Duration(seconds: 35));
      final response = await http.Response.fromStream(streamedResponse);

      Map<String, dynamic> body = {};
      try {
        body = jsonDecode(utf8.decode(response.bodyBytes));
      } catch (_) {}

      final String serverMessage =
          (body['mensaje'] ?? body['message'] ?? body['error'] ?? '').toString();

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw BadRequestException(
          friendlyHttpErrorMessage(
            response.statusCode,
            serverMessage,
            defaultMsg: response.statusCode == 403
                ? null
                : 'No se pudo subir la foto de perfil. Por favor elige otra imagen e intenta de nuevo.',
          ),
        );
      }

      UserSession updatedProfile;
      if (body['data'] != null && body['data'] is Map<String, dynamic>) {
        updatedProfile = UserSession.fromJson(body['data']);
      } else {
        final current = await AuthStorage.getCachedProfile();
        updatedProfile = (current ??
                UserSession(
                  id: 0,
                  nombre: await AuthStorage.getUserName() ?? '',
                  correo: await AuthStorage.getEmail() ?? '',
                  rolNombre: await AuthStorage.getRole() ?? '',
                ))
            .copyWith(
          urlImagenPerfil: body['urlImagenPerfil']?.toString() ??
              body['imagenPerfil']?.toString(),
        );
      }

      await AuthStorage.saveProfile(updatedProfile);
      return updatedProfile;
    } on SocketException {
      throw NoInternetException();
    } on TimeoutException {
      throw ServerTimeoutException();
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(friendlyErrorMessage(e.toString()));
    }
  }

  /// Obtiene los datos del usuario autenticado mediante /api/auth/me
  static Future<UserSession?> getMe({String? token}) async {
    final authToken = token ?? await AuthStorage.getToken();
    if (authToken == null || authToken.isEmpty) return null;

    try {
      final uri = Uri.parse(ApiConstants.me);
      final response = await http
          .get(uri, headers: {'Authorization': 'Bearer $authToken'})
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final body = jsonDecode(utf8.decode(response.bodyBytes));
        if (body['success'] == true && body['data'] != null) {
          return UserSession.fromJson(body['data']);
        }
      }
    } catch (_) {}
    return null;
  }

  /// Cierra la sesión en el servidor y limpia almacenamiento local
  static Future<void> logout() async {
    try {
      final token = await AuthStorage.getToken();
      if (token != null && token.isNotEmpty) {
        final uri = Uri.parse(ApiConstants.logout);
        await http
            .post(uri, headers: {'Authorization': 'Bearer $token'})
            .timeout(const Duration(seconds: 5));
      }
    } catch (_) {} finally {
      await AuthStorage.clearSession();
    }
  }
}
