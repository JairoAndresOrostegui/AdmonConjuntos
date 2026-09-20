import 'package:flutter_test/flutter_test.dart';

import 'package:flutter/material.dart';
import 'package:admon_conjuntos/app/theme/app_theme.dart';

void main() {
  testWidgets('application theme renders on a mobile viewport', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: const Scaffold(body: Text('Administración de conjuntos')),
      ),
    );
    expect(find.text('Administración de conjuntos'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
