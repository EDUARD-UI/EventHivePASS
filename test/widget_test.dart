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

  testWidgets('MainNavigationScreen displays footer bar with Scanner and Profile options in Spanish', (WidgetTester tester) async {
    await tester.pumpWidget(
      const EventhivePassApp(
        initialIsLoggedIn: true,
        userEmail: 'operador@eventhive.com',
        userRole: 'OPERADOR',
      ),
    );
    await tester.pump();

    // Verify footer bar items
    expect(find.text('Escáner'), findsWidgets);
    expect(find.text('Perfil'), findsWidgets);

    // Tap on Profile tab
    await tester.tap(find.text('Perfil').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    // Verify Profile screen appears in Spanish with image design elements
    expect(find.text('Editar Perfil'), findsOneWidget);
    expect(find.text('Nombre Completo'), findsOneWidget);
    expect(find.text('GUARDAR CAMBIOS'), findsOneWidget);
    expect(find.text('Rol'), findsOneWidget);
    expect(find.text('Operador'), findsOneWidget);
  });
}
