
import 'package:flutter_test/flutter_test.dart';
import 'package:cliente_monedas/main.dart';

void main() {
  testWidgets('Muestra la pantalla de inicio de sesión',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MonedasApp());

    expect(find.text('Cambio de Monedas'), findsOneWidget);
    expect(find.text('Iniciar sesión'), findsOneWidget);
    expect(find.text('Usuario'), findsOneWidget);
    expect(find.text('Contraseña'), findsOneWidget);
  });
}