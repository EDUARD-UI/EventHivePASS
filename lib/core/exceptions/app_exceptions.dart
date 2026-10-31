/// Excepción base para errores de comunicación y negocio de la aplicación
class ApiException implements Exception {
  final String message;
  final int? statusCode;

  ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

/// Excepción cuando los datos enviados no son válidos
class BadRequestException extends ApiException {
  BadRequestException([
    super.message = 'Los datos ingresados no pudieron procesarse. Por favor, verifica la información e inténtalo de nuevo.',
  ]) : super(statusCode: 400);
}

/// Excepción cuando el correo o contraseña son incorrectos
class InvalidCredentialsException extends ApiException {
  InvalidCredentialsException([
    super.message = 'El correo electrónico o la contraseña ingresados no son correctos.',
  ]) : super(statusCode: 401);
}

/// Excepción cuando el usuario no tiene rol autorizado
class UnauthorizedRoleException extends ApiException {
  final String role;

  UnauthorizedRoleException({
    required this.role,
    String message = 'Esta aplicación es de uso exclusivo para Representantes y Operadores autorizados.',
  }) : super(message, statusCode: 403);
}

/// Excepción cuando el operador no cuenta con el permiso requerido
class NoCheckinPermissionException extends ApiException {
  NoCheckinPermissionException([
    super.message = 'Tu cuenta de operador no cuenta con el permiso requerido para validar boletos.',
  ]) : super(statusCode: 403);
}

/// Excepción cuando la cuenta está inactiva o deshabilitada
class AccountDisabledException extends ApiException {
  AccountDisabledException([
    super.message = 'Tu cuenta se encuentra inactiva en el sistema. Por favor, contacta a tu administrador.',
  ]) : super(statusCode: 403);
}

/// Excepción cuando no hay conexión a internet
class NoInternetException extends ApiException {
  NoInternetException([
    super.message = 'No se pudo establecer conexión. Revisa tu conexión a internet o datos móviles e intenta de nuevo.',
  ]);
}

/// Excepción cuando la solicitud supera el tiempo de espera
class ServerTimeoutException extends ApiException {
  ServerTimeoutException([
    super.message = 'La respuesta tardó más de lo esperado. Por favor, intenta de nuevo en unos momentos.',
  ]);
}
