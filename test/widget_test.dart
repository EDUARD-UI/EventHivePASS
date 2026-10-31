import 'package:flutter_test/flutter_test.dart';
import 'package:eventhive_pass/main.dart';

void main() {
  testWidgets('App launches login smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(
      const EventhivePassApp(
        initialIsLoggedIn: false,
        userEmail: '',
        userRole: '',
      ),
    );

    expect(find.text('Correo Electrónico'), findsOneWidget);
    expect(find.text('Contraseña'), findsOneWidget);
    expect(find.text('Acceder al Escáner'), findsOneWidget);
  });

  testWidgets('MainNavigationScreen displays footer bar with Scanner and Profile options', (WidgetTester tester) async {
    await tester.pumpWidget(
      const EventhivePassApp(
        initialIsLoggedIn: true,
        userEmail: 'operador@eventhive.com',
        userRole: 'OPERADOR',
      ),
    );
    await tester.pump();

    // Verify footer bar items
    expect(find.text('Escáner'), findsOneWidget);
    expect(find.text('Perfil'), findsOneWidget);

    // Tap on Profile tab
    await tester.tap(find.text('Perfil'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Verify Profile screen appears with image design elements
    expect(find.text('Edit Profile'), findsOneWidget);
    expect(find.text('Full Name'), findsOneWidget);
    expect(find.text('SAVE CHANGES'), findsOneWidget);
  });
}
