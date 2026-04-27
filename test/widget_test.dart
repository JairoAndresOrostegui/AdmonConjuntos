import 'package:admon_conjuntos/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('renders login title', (tester) async {
    await tester.pumpWidget(const JuninApp());

    expect(find.text('Conjunto Residencial Junin II'), findsOneWidget);
    expect(find.text('Iniciar sesion'), findsOneWidget);
  });
}
