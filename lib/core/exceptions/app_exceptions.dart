/// Excepción base para errores de comunicación y negocio de la API EventHive
class ApiException implements Exception {
  final String message;
  final int? statusCode;

  ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

/// Excepción cuando la solicitud contiene parámetros o formatos inválidos (HTTP 400 Bad Request)
class BadRequestException extends ApiException {
  BadRequestException([
    super.message = 'La solicitud no pudo procesarse. Por favor, verifica la información ingresada e inténtalo de nuevo.',
  ]) : super(statusCode: 400);
}

/// Excepción cuando las credenciales (correo o contraseña) son inválidas
class InvalidCredentialsException extends ApiException {
  InvalidCredentialsException([super.message = 'El correo o la contraseña ingresados no son correctos.'])
      : super(statusCode: 401);
}

/// Excepción cuando el usuario no tiene rol de REPRESENTANTE ni OPERADOR
class UnauthorizedRoleException extends ApiException {
  final String role;

  UnauthorizedRoleException({
    required this.role,
    String message = 'Esta aplicación es de uso exclusivo para Representantes y Operadores autorizados con permiso de check-in.',
  }) : super(message, statusCode: 403);
}

/// Excepción cuando el usuario con rol OPERADOR carece del permiso 'CHECK_IN'
class NoCheckinPermissionException extends ApiException {
  NoCheckinPermissionException([
    super.message = 'Tu cuenta de operador no cuenta con el permiso requerido de "CHECK_IN" para validar boletos.',
  ]) : super(statusCode: 403);
}

/// Excepción cuando la cuenta del usuario está inactiva o suspendida
class AccountDisabledException extends ApiException {
  AccountDisabledException([
    super.message = 'Tu cuenta se encuentra inactiva o deshabilitada en el sistema. Contacta al administrador.',
  ]) : super(statusCode: 403);
}

/// Excepción cuando no hay conexión a internet o el host no responde
class NoInternetException extends ApiException {
  NoInternetException([
    super.message = 'No se pudo conectar con el servidor. Revisa tu conexión a internet.',
  ]);
}

/// Excepción cuando la solicitud supera el tiempo de espera
class ServerTimeoutException extends ApiException {
  ServerTimeoutException([
    super.message = 'El servidor tardó demasiado en responder. Por favor, intenta de nuevo.',
  ]);
}
