import 'package:flutter_test/flutter_test.dart';
import 'package:registro_diario/main.dart';

void main() {
  testWidgets('La pantalla principal de Registro Diario aparece', (tester) async {
    await tester.pumpWidget(const RegistroApp());
    expect(find.text('REGISTRO DIARIO'), findsOneWidget);
    expect(find.text('NUEVO REGISTRO'), findsOneWidget);
  });
}
