import 'package:flutter/material.dart';

import '../features/administration/presentation/administration_gate.dart';
import 'routes/app_routes.dart';
import 'theme/app_theme.dart';

class AdmonConjuntosApp extends StatelessWidget {
  const AdmonConjuntosApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Administración de conjuntos',
      theme: AppTheme.light(),
      routes: {
        '/': (_) => const AdministrationGate(),
        AppRoutes.administration: (_) => const AdministrationGate(),
      },
    );
  }
}
