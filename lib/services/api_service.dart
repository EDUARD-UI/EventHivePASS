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

  /// Transforma respuestas técnicas de error 400 Bad Request en mensajes amigables y comprensibles
  static String friendlyBadRequestMessage(String serverMessage, {String? defaultMsg}) {
    final lower = serverMessage.toLowerCase().trim();

    if (lower.isEmpty ||
        lower == 'bad request' ||
        lower.contains('validation failed') ||
        lower.contains('syntax error') ||
        lower.contains('malformed') ||
        lower.contains('invalid request body') ||
        lower.contains('required request body is missing')) {
      return defaultMsg ??
          'La solicitud no pudo procesarse. Por favor verifica que los datos ingresados sean correctos.';
    }

    if (lower.contains('telefono') || lower.contains('teléfono') || lower.contains('phone')) {
      return 'Por favor ingresa un número de teléfono válido (ejemplo: +573001234567 o 3001234567).';
    }

    if (lower.contains('nombre') || lower.contains('name')) {
      return 'Por favor ingresa un nombre válido (solo letras y espacios).';
    }

    if (lower.contains('imagen') ||
        lower.contains('archivo') ||
        lower.contains('file') ||
        lower.contains('multipart') ||
        lower.contains('format')) {
      return 'El archivo seleccionado no es válido o supera el límite permitido (máximo 5 MB en formato JPG o PNG).';
    }

    if (lower.contains('correo') || lower.contains('email')) {
      return 'Por favor ingresa un correo electrónico válido.';
    }

    if (lower.contains('clave') || lower.contains('password') || lower.contains('contraseña')) {
      return 'La contraseña no cumple con los requisitos del sistema.';
    }

    return serverMessage;
  }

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
      } catch (_) {
        // En caso de que el servidor devuelva HTML u otro formato
      }

      final bool isSuccess = body['success'] == true;
      final String mensaje =
          (body['mensaje'] ?? body['message'] ?? body['error'] ?? '')
              .toString();

      // Validación de respuestas fallidas
      if (response.statusCode < 200 ||
          response.statusCode >= 300 ||
          !isSuccess) {
        final lowerMsg = mensaje.toLowerCase();

        // 401 o credenciales incorrectas
        if (response.statusCode == 401 ||
            (response.statusCode == 400 &&
                (lowerMsg.contains('credencial') ||
                    lowerMsg.contains('bad credentials') ||
                    lowerMsg.contains('contraseña') ||
                    lowerMsg.contains('clave') ||
                    lowerMsg.contains('usuario no encontrado') ||
                    lowerMsg.contains('no existe')))) {
          throw InvalidCredentialsException(
            mensaje.isNotEmpty
                ? mensaje
                : 'El correo electrónico o la contraseña ingresados son incorrectos.',
          );
        }

        // 400 Bad Request genérico en login
        if (response.statusCode == 400) {
          throw BadRequestException(
            friendlyBadRequestMessage(
              mensaje,
              defaultMsg:
                  'Los datos de acceso ingresados no tienen un formato válido. Por favor verifica tu correo y contraseña.',
            ),
          );
        }

        // 403 Forbidden o cuenta inactiva
        if (response.statusCode == 403 ||
            lowerMsg.contains('inactiv') ||
            lowerMsg.contains('deshabilitad') ||
            lowerMsg.contains('bloquead') ||
            lowerMsg.contains('suspendid')) {
          throw AccountDisabledException(
            mensaje.isNotEmpty
                ? mensaje
                : 'Tu cuenta no tiene autorización o se encuentra inactiva.',
          );
        }

        // Error 500 u otros
        throw ApiException(
          mensaje.isNotEmpty
              ? mensaje
              : 'Error de respuesta del servidor (${response.statusCode})',
          statusCode: response.statusCode,
        );
      }

      // Respuesta exitosa del backend
      if (body['data'] == null) {
        throw ApiException(
          'Respuesta de autenticación incompleta del servidor.',
        );
      }

      final loginData = LoginResponseData.fromJson(body['data']);

      // Consultar perfil para obtener datos extendidos y rol confirmado
      UserSession? me;
      try {
        me = await getMe(token: loginData.accessToken);
      } catch (_) {}

      // Normalizar nombre de rol (eliminar prefijo ROLE_ si viene)
      final rawRole =
          (me?.rolNombre.isNotEmpty == true ? me!.rolNombre : loginData.rol)
              .trim();
      final normalizedRole = rawRole
          .toUpperCase()
          .replaceAll('ROLE_', '')
          .trim();

      // REGLA DE NEGOCIO OBLIGATORIA:
      // Solo REPRESENTANTE y OPERADOR pueden acceder a EventhivePASS
      final bool isRepresentante = normalizedRole == 'REPRESENTANTE';
      final bool isOperador = normalizedRole == 'OPERADOR';

      if (!isRepresentante && !isOperador) {
        throw UnauthorizedRoleException(
          role: rawRole.isNotEmpty ? rawRole : 'Sin rol asignado',
          message:
              'Esta aplicación es de uso exclusivo para Representantes y Operadores con permiso de check-in. Tu rol ($rawRole) no tiene autorización para acceder.',
        );
      }

      // Si es OPERADOR, verificar que cuente con permiso de CHECK_IN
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
            'Tu cuenta de operador no cuenta con el permiso requerido de "CHECK_IN" para validar boletos.',
          );
        }
      }

      // Guardar sesión y perfil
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
      throw ApiException(
        'Sesión no encontrada. Por favor inicia sesión nuevamente.',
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
          (body['mensaje'] ??
                  (isSuccess ? 'Boleto válido' : 'Boleto rechazado'))
              .toString();
      final String mensaje = response.statusCode == 400
          ? _friendlyCheckinBadRequest(serverMessage)
          : serverMessage;

      String? localidad;
      String? evento;
      String? nombreComprador;

      // Intentar extraer datos del boleto desde la respuesta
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

  static String _friendlyCheckinBadRequest(String serverMessage) {
    final message = serverMessage.toLowerCase();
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
      return 'El boleto no es válido o no fue encontrado en el sistema.';
    }
    if (message.contains('evento') || message.contains('pertenece')) {
      return 'Este boleto no corresponde al evento seleccionado.';
    }
    return 'No se pudo validar el boleto. Por favor verifica que el código pertenezca a la organización.';
  }

  /// Obtiene los datos del perfil del usuario autenticado (/api/usuarios/perfil o /api/auth/me)
  static Future<UserSession> getProfile({String? token}) async {
    final authToken = token ?? await AuthStorage.getToken();
    if (authToken == null || authToken.isEmpty) {
      throw ApiException('Sesión no encontrada. Inicia sesión nuevamente.', statusCode: 401);
    }

    try {
      // 1. Probar endpoint específico /api/usuarios/perfil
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
      } else if (response.statusCode == 400) {
        Map<String, dynamic> body = {};
        try {
          body = jsonDecode(utf8.decode(response.bodyBytes));
        } catch (_) {}
        final msg = body['mensaje']?.toString() ?? 'Error al consultar perfil';
        throw BadRequestException(friendlyBadRequestMessage(msg));
      }
    } catch (e) {
      if (e is BadRequestException) rethrow;
    }

    // 2. Si /api/usuarios/perfil falla, consultar /api/auth/me como respaldo
    final me = await getMe(token: authToken);
    if (me != null) {
      await AuthStorage.saveProfile(me);
      return me;
    }

    // 3. Si no hay conexión o falla, intentar perfil en caché local
    final cached = await AuthStorage.getCachedProfile();
    if (cached != null) return cached;

    throw ApiException('No se pudo cargar la información del perfil.');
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
      throw ApiException('Sesión no encontrada. Inicia sesión nuevamente.', statusCode: 401);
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

      if (response.statusCode == 400) {
        throw BadRequestException(
          friendlyBadRequestMessage(
            serverMessage,
            defaultMsg:
                'Los datos ingresados no son válidos. Por favor, verifica el nombre y teléfono e inténtalo de nuevo.',
          ),
        );
      }

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiException(
          serverMessage.isNotEmpty
              ? serverMessage
              : 'Error al actualizar el perfil (${response.statusCode})',
          statusCode: response.statusCode,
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
      throw ApiException(e.toString());
    }
  }

  /// Sube y actualiza la foto de perfil del usuario en Supabase Storage vía backend
  static Future<UserSession> uploadProfileImage(File imageFile) async {
    if (!await imageFile.exists()) {
      throw BadRequestException('El archivo de imagen no existe o no se puede leer.');
    }

    final fileSize = await imageFile.length();
    if (fileSize > 5 * 1024 * 1024) {
      throw BadRequestException(
        'La imagen excede el tamaño máximo permitido de 5 MB. Por favor elige una imagen más ligera.',
      );
    }

    final token = await AuthStorage.getToken();
    if (token == null || token.isEmpty) {
      throw ApiException('Sesión no encontrada. Inicia sesión nuevamente.', statusCode: 401);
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

      if (response.statusCode == 400) {
        throw BadRequestException(
          friendlyBadRequestMessage(
            serverMessage,
            defaultMsg:
                'No se pudo subir la foto de perfil. Asegúrate de que sea un archivo JPG o PNG válido menor a 5 MB.',
          ),
        );
      }

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiException(
          serverMessage.isNotEmpty
              ? serverMessage
              : 'Error al subir la imagen (${response.statusCode})',
          statusCode: response.statusCode,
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
      throw ApiException(e.toString());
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
        await http
            .post(uri, headers: {'Authorization': 'Bearer $token'})
            .timeout(const Duration(seconds: 5));
      }
    } catch (_) {
      // Proceder con limpieza local aún si la llamada falla
    } finally {
      await AuthStorage.clearSession();
    }
  }
}
