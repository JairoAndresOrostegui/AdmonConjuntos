import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:admon_conjuntos/features/administration/domain/administration_models.dart';
import 'package:admon_conjuntos/features/administration/presentation/module_page.dart';

void main() {
  const definition = ModuleDefinition(
    'finance',
    'Finanzas',
    'Cartera del conjunto',
  );
  const records = [
    ModuleRecord(
      id: 'charge-1',
      data: {
        'concept': 'Cuota administración',
        'amount': 35000000,
        'status': 'published',
        'dueDate': '2026-09-30',
      },
      fromCache: false,
    ),
  ];

  testWidgets('renders module data on a mobile viewport without overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ModuleRecordsView(definition: definition, records: records),
        ),
      ),
    );

    expect(find.text('Finanzas'), findsOneWidget);
    expect(find.text('Cuota administración'), findsOneWidget);
    expect(find.text(r'$350.000 COP'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows an offline cache warning', (tester) async {
    const cached = [
      ModuleRecord(
        id: 'cached',
        data: {'concept': 'Dato local'},
        fromCache: true,
      ),
    ];
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ModuleRecordsView(definition: definition, records: cached),
        ),
      ),
    );
    expect(find.textContaining('Sin conexión'), findsOneWidget);
  });

  testWidgets('error view offers a retry action', (tester) async {
    var retried = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ModuleErrorView(
            message: 'Sin red',
            onRetry: () => retried = true,
          ),
        ),
      ),
    );
    await tester.tap(find.text('Reintentar'));
    expect(retried, isTrue);
  });

  test('maps permission and network errors to safe messages', () {
    expect(
      friendlyFirebaseError(
        FirebaseException(plugin: 'firestore', code: 'permission-denied'),
      ),
      contains('permisos'),
    );
    expect(
      friendlyFirebaseError(
        FirebaseException(plugin: 'firestore', code: 'unavailable'),
      ),
      contains('conexión'),
    );
    expect(
      friendlyFirebaseError(Exception('secret backend detail')),
      isNot(contains('secret')),
    );
  });
}
