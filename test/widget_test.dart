import 'package:admon_conjuntos/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('muestra el login y las cuentas rápidas', (tester) async {
    await tester.pumpWidget(JuninApp.demo());
    await tester.pump();

    expect(find.textContaining('Conjunto Residencial'), findsOneWidget);
    expect(find.text('Iniciar sesión'), findsOneWidget);
    expect(find.text('Accesos rápidos de prueba'), findsOneWidget);
  });

  testWidgets('permite ingresar como administrador', (tester) async {
    await tester.pumpWidget(JuninApp.demo());
    await tester.pump();

    await tester.enterText(
      find.byKey(const Key('login-email')),
      'admin@juninii.demo',
    );
    await tester.enterText(
      find.byKey(const Key('login-password')),
      'Admin123*',
    );
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Panel administrativo'), findsOneWidget);
    expect(find.text('Resumen'), findsWidgets);
    expect(find.text('Usuarios'), findsWidgets);
    expect(find.text('Propiedades'), findsWidgets);
    expect(
      find.text('Estos son los datos actuales guardados en Firebase.'),
      findsOneWidget,
    );
    expect(find.textContaining('Los datos se reinician'), findsNothing);
  });

  testWidgets('rechaza credenciales incorrectas', (tester) async {
    await tester.pumpWidget(JuninApp.demo());
    await tester.pump();
    await tester.enterText(
      find.byKey(const Key('login-email')),
      'admin@juninii.demo',
    );
    await tester.enterText(
      find.byKey(const Key('login-password')),
      'incorrecta',
    );
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Correo o contraseña incorrectos.'), findsOneWidget);
  });

  testWidgets('dirige al miembro de junta a su portal', (tester) async {
    await tester.pumpWidget(JuninApp.demo());
    await tester.pump();
    await _login(tester, 'junta1@juninii.demo', 'Junta123*');

    expect(find.text('Portal de junta'), findsOneWidget);
    expect(find.text('Directorio de junta'), findsOneWidget);
  });

  testWidgets('dirige al residente y muestra su propiedad', (tester) async {
    await tester.pumpWidget(JuninApp.demo());
    await tester.pump();
    await _login(tester, 'residente2@juninii.demo', 'Residente123*');

    expect(find.text('Portal de residente'), findsOneWidget);
    expect(
      find.text('Conjunto Junin II · Manzana B · Casa 12'),
      findsOneWidget,
    );
    expect(find.textContaining('Inmobiliaria Demo Santander'), findsOneWidget);
  });
}

Future<void> _login(WidgetTester tester, String email, String password) async {
  await tester.enterText(find.byKey(const Key('login-email')), email);
  await tester.enterText(find.byKey(const Key('login-password')), password);
  await tester.tap(find.byKey(const Key('login-submit')));
  await tester.pump(const Duration(milliseconds: 300));
}
