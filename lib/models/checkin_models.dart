class CheckinResult {
  final bool isSuccess;
  final String message;
  final String qrCode;
  final DateTime timestamp;
  final int? statusCode;
  final String? localidad;
  final String? evento;
  final String? nombreComprador;

  CheckinResult({
    required this.isSuccess,
    required this.message,
    required this.qrCode,
    required this.timestamp,
    this.statusCode,
    this.localidad,
    this.evento,
    this.nombreComprador,
  });

  bool get isAlreadyUsed =>
      message.toLowerCase().contains('ya fue') ||
      message.toLowerCase().contains('utilizado') ||
      message.toLowerCase().contains('usado');

  bool get isInvalid =>
      message.toLowerCase().contains('no encontrado') ||
      message.toLowerCase().contains('inválido') ||
      message.toLowerCase().contains('invalido');
}
