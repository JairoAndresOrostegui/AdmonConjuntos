import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../app/theme/app_theme.dart';
import '../data/administration_repository.dart';
import '../domain/administration_models.dart';

class ModulePage extends StatefulWidget {
  const ModulePage({
    required this.definition,
    required this.membership,
    required this.repository,
    super.key,
  });

  final ModuleDefinition definition;
  final Membership membership;
  final AdministrationRepository repository;

  @override
  State<ModulePage> createState() => _ModulePageState();
}

class _ModulePageState extends State<ModulePage> {
  int _retry = 0;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<ModuleRecord>>(
      key: ValueKey(_retry),
      stream: widget.repository.watchModuleRecords(
        widget.membership,
        widget.definition.key,
      ),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return ModuleErrorView(
            message: friendlyFirebaseError(snapshot.error!),
            onRetry: () => setState(() => _retry++),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        return ModuleRecordsView(
          definition: widget.definition,
          records: snapshot.data!,
        );
      },
    );
  }
}

class ModuleRecordsView extends StatelessWidget {
  const ModuleRecordsView({
    required this.definition,
    required this.records,
    super.key,
  });

  final ModuleDefinition definition;
  final List<ModuleRecord> records;

  @override
  Widget build(BuildContext context) {
    final fromCache =
        records.isNotEmpty && records.every((item) => item.fromCache);
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 40),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppTheme.primarySoft,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(_moduleIcon(definition.key), color: AppTheme.primary),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    definition.label,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(definition.description),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: AppTheme.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.border),
              ),
              child: Text(
                '${records.length} registros',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textSecondary,
                ),
              ),
            ),
          ],
        ),
        if (fromCache) ...[
          const SizedBox(height: 12),
          const MaterialBanner(
            content: Text(
              'Sin conexión: se muestran los últimos datos guardados en este dispositivo.',
            ),
            leading: Icon(Icons.cloud_off_outlined),
            actions: [SizedBox.shrink()],
          ),
        ],
        const SizedBox(height: 24),
        if (records.isEmpty)
          const _EmptyModule()
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 1100
                  ? 3
                  : constraints.maxWidth >= 650
                  ? 2
                  : 1;
              final width =
                  (constraints.maxWidth - ((columns - 1) * 16)) / columns;
              return Wrap(
                spacing: 16,
                runSpacing: 16,
                children: records
                    .map(
                      (record) => SizedBox(
                        width: width,
                        child: _RecordCard(
                          record: record,
                          moduleKey: definition.key,
                        ),
                      ),
                    )
                    .toList(),
              );
            },
          ),
      ],
    );
  }
}

class _RecordCard extends StatelessWidget {
  const _RecordCard({required this.record, required this.moduleKey});

  final ModuleRecord record;
  final String moduleKey;

  @override
  Widget build(BuildContext context) {
    final title =
        _firstText(record.data, _titleFields[moduleKey] ?? const ['name']) ??
        record.id;
    final fields = record.data.entries
        .where(
          (entry) => _visibleFields.contains(entry.key) && entry.value != title,
        )
        .take(6)
        .toList();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppTheme.primarySurface,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    _moduleIcon(moduleKey),
                    color: AppTheme.primary,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
              ],
            ),
            if (moduleKey == 'users' && record.data['qrToken'] is String) ...[
              const SizedBox(height: 16),
              Center(
                child: Semantics(
                  label: 'Código QR de $title',
                  child: QrImageView(
                    data: record.data['qrToken'] as String,
                    size: 112,
                    backgroundColor: AppTheme.white,
                  ),
                ),
              ),
            ],
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: Divider(height: 1),
            ),
            for (final entry in fields)
              Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 112,
                      child: Text(
                        _labels[entry.key] ?? entry.key,
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                    ),
                    Expanded(child: Text(_format(entry.key, entry.value))),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  String? _firstText(Map<String, dynamic> data, List<String> fields) {
    for (final field in fields) {
      final value = data[field];
      if (value is String && value.isNotEmpty) return value;
    }
    return null;
  }

  String _format(String key, Object? value) {
    if (value == null) return '—';
    if (value is bool) return value ? 'Sí' : 'No';
    if (value is Timestamp) {
      return value.toDate().toLocal().toString().split('.').first;
    }
    if (value is List) {
      return value.map((item) => item.toString()).join(', ');
    }
    if (value is Map) {
      return value.entries.map((e) => '${e.key}: ${e.value}').join(' · ');
    }
    if (value is num && _moneyFields.contains(key)) {
      final pesos = value ~/ 100;
      final digits = pesos.toString();
      final formatted = digits.replaceAllMapped(
        RegExp(r'\B(?=(\d{3})+(?!\d))'),
        (_) => '.',
      );
      return '\$$formatted COP';
    }
    return value.toString();
  }
}

class _EmptyModule extends StatelessWidget {
  const _EmptyModule();

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(28),
        child: Row(
          children: [
            Icon(Icons.inbox_outlined, size: 40),
            SizedBox(width: 16),
            Expanded(
              child: Text('No hay registros disponibles para este conjunto.'),
            ),
          ],
        ),
      ),
    );
  }
}

class ModuleErrorView extends StatelessWidget {
  const ModuleErrorView({
    required this.message,
    required this.onRetry,
    super.key,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 76,
                height: 76,
                decoration: const BoxDecoration(
                  color: AppTheme.primarySoft,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.cloud_off_outlined,
                  size: 34,
                  color: AppTheme.primary,
                ),
              ),
              const SizedBox(height: 16),
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

IconData _moduleIcon(String key) => switch (key) {
  'users' => Icons.people_outline_rounded,
  'organization' => Icons.corporate_fare_outlined,
  'finance' => Icons.account_balance_wallet_outlined,
  'board' => Icons.groups_outlined,
  'events' => Icons.event_outlined,
  'inventory' => Icons.inventory_2_outlined,
  'payments' => Icons.payments_outlined,
  _ => Icons.widgets_outlined,
};

String friendlyFirebaseError(Object error) {
  final code = error is FirebaseException ? error.code : '';
  return switch (code) {
    'permission-denied' =>
      'No tienes permisos para consultar esta información.',
    'unavailable' =>
      'No hay conexión con el servidor. Revisa tu red e inténtalo nuevamente.',
    'unauthenticated' => 'Tu sesión venció. Cierra sesión e ingresa de nuevo.',
    'deadline-exceeded' => 'La consulta tardó demasiado. Inténtalo nuevamente.',
    _ => 'No fue posible cargar la información. Inténtalo nuevamente.',
  };
}

const _titleFields = <String, List<String>>{
  'users': ['displayName', 'email'],
  'organization': ['name'],
  'finance': ['concept'],
  'board': ['title'],
  'events': ['title'],
  'inventory': ['name'],
  'payments': ['reference'],
};

const _visibleFields = {
  'displayName',
  'email',
  'roles',
  'propertyNodeIds',
  'type',
  'status',
  'monthlyCost',
  'concept',
  'amount',
  'balance',
  'dueDate',
  'startsAt',
  'location',
  'budget',
  'income',
  'quantity',
  'acquisitionCost',
  'reference',
  'currency',
};
const _moneyFields = {
  'monthlyCost',
  'amount',
  'balance',
  'budget',
  'income',
  'acquisitionCost',
};
const _labels = <String, String>{
  'displayName': 'Persona',
  'email': 'Correo',
  'roles': 'Roles',
  'propertyNodeIds': 'Unidades',
  'type': 'Tipo',
  'status': 'Estado',
  'monthlyCost': 'Costo mensual',
  'concept': 'Concepto',
  'amount': 'Valor',
  'balance': 'Saldo',
  'dueDate': 'Vencimiento',
  'startsAt': 'Fecha',
  'location': 'Lugar',
  'budget': 'Presupuesto',
  'income': 'Ingreso',
  'quantity': 'Cantidad',
  'acquisitionCost': 'Costo',
  'reference': 'Referencia',
  'currency': 'Moneda',
};
