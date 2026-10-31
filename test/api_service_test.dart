import 'package:flutter_test/flutter_test.dart';
import 'package:eventhive_pass/services/api_service.dart';

void main() {
  group('ApiService.friendlyHttpErrorMessage', () {
    test('preserves useful backend messages without showing HTTP codes', () {
      for (final backendMessage in [
        'HTTP 403: No tiene permiso para validar este tiquete',
        'No tiene permiso para validar este tiquete 403',
      ]) {
        expect(
          ApiService.friendlyHttpErrorMessage(403, backendMessage),
          'No tiene permiso para validar este tiquete',
        );
      }
    });

    test('uses a friendly message for a generic bad request', () {
      final message = ApiService.friendlyHttpErrorMessage(
        400,
        '400 Bad Request',
      );

      expect(message, contains('Verifica los datos'));
      expect(message, isNot(contains('400')));
    });

    test('uses a friendly fallback for an uncommon server status', () {
      final message = ApiService.friendlyHttpErrorMessage(599, '');

      expect(message, contains('servicio no está disponible'));
      expect(message, isNot(contains('599')));
    });
  });
}
