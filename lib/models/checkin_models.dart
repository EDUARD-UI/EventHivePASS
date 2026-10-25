class CheckinResult {
  final bool isSuccess;
  final String message;
  final String qrCode;
  final DateTime timestamp;
  final int? statusCode;

  CheckinResult({
    required this.isSuccess,
    required this.message,
    required this.qrCode,
    required this.timestamp,
    this.statusCode,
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
