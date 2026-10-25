import 'package:flutter_test/flutter_test.dart';
import 'package:eventhive_pass/main.dart';

void main() {
  testWidgets('App launches smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(
      const EventhivePassApp(
        initialIsLoggedIn: false,
        userEmail: '',
        userRole: '',
      ),
    );

    expect(find.text('Iniciar Sesión'), findsOneWidget);
    expect(find.text('Correo Electrónico'), findsOneWidget);
    expect(find.text('Contraseña'), findsOneWidget);
    expect(find.text('Acceder al Escáner'), findsOneWidget);
  });
}
