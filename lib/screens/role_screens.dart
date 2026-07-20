import 'package:flutter/material.dart';

import '../data/app_repository.dart';
import '../models/domain_models.dart';

class BoardScreen extends StatelessWidget {
  const BoardScreen({
    super.key,
    required this.repository,
    required this.currentUser,
    required this.onLogout,
  });

  final AppRepository repository;
  final ResidentUser currentUser;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final unit = repository.unitById(currentUser.unitId);
    final board = repository.users
        .where((user) => user.role == UserRole.boardMember && user.active)
        .toList();
    return _RoleScaffold(
      title: 'Portal de junta',
      currentUser: currentUser,
      onLogout: onLogout,
      children: [
        _WelcomeCard(
          icon: Icons.groups_2_rounded,
          title: 'Bienvenido, ${currentUser.fullName}',
          text:
              'Acceso de consulta para miembros de junta. Los módulos de actas, decisiones y comunicaciones se incorporarán en las siguientes fases.',
        ),
        const SizedBox(height: 16),
        _PropertySummary(repository: repository, unit: unit),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Directorio de junta',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 10),
                ...board.map(
                  (member) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const CircleAvatar(
                      child: Icon(Icons.person_outline),
                    ),
                    title: Text(member.fullName),
                    subtitle: Text('${member.email} · ${member.phone}'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class ResidentScreen extends StatelessWidget {
  const ResidentScreen({
    super.key,
    required this.repository,
    required this.currentUser,
    required this.onLogout,
  });

  final AppRepository repository;
  final ResidentUser currentUser;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final unit = repository.unitById(currentUser.unitId);
    return _RoleScaffold(
      title: 'Portal de residente',
      currentUser: currentUser,
      onLogout: onLogout,
      children: [
        _WelcomeCard(
          icon: Icons.home_rounded,
          title: 'Hola, ${currentUser.firstName}',
          text:
              '${currentUser.residencyStatus.label} · ${currentUser.email} · ${currentUser.phone}',
        ),
        const SizedBox(height: 16),
        _PropertySummary(repository: repository, unit: unit, showPeople: true),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Próximos servicios',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                const Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    Chip(
                      avatar: Icon(Icons.receipt_long_outlined),
                      label: Text('Estado de cuenta'),
                    ),
                    Chip(
                      avatar: Icon(Icons.support_agent_outlined),
                      label: Text('PQRS'),
                    ),
                    Chip(
                      avatar: Icon(Icons.event_available_outlined),
                      label: Text('Reservas'),
                    ),
                    Chip(
                      avatar: Icon(Icons.campaign_outlined),
                      label: Text('Comunicados'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _RoleScaffold extends StatelessWidget {
  const _RoleScaffold({
    required this.title,
    required this.currentUser,
    required this.onLogout,
    required this.children,
  });
  final String title;
  final ResidentUser currentUser;
  final VoidCallback onLogout;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(title),
      actions: [
        if (MediaQuery.sizeOf(context).width >= 650)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Center(child: Text(currentUser.fullName)),
          ),
        IconButton(
          tooltip: 'Cerrar sesión',
          onPressed: onLogout,
          icon: const Icon(Icons.logout_rounded),
        ),
        const SizedBox(width: 8),
      ],
    ),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 980),
        child: ListView(padding: const EdgeInsets.all(24), children: children),
      ),
    ),
  );
}

class _WelcomeCard extends StatelessWidget {
  const _WelcomeCard({
    required this.icon,
    required this.title,
    required this.text,
  });
  final IconData icon;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(radius: 28, child: Icon(icon, size: 30)),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 8),
                Text(text),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _PropertySummary extends StatelessWidget {
  const _PropertySummary({
    required this.repository,
    required this.unit,
    this.showPeople = false,
  });
  final AppRepository repository;
  final ResidentialUnit? unit;
  final bool showPeople;

  @override
  Widget build(BuildContext context) {
    if (unit == null) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('No hay una propiedad vinculada.'),
        ),
      );
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Información de la propiedad',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 14),
            _row('Ubicación', repository.unitDisplayName(unit!)),
            _row('Ocupación', unit!.occupancyType.label),
            _row('Propietario', unit!.ownerName),
            _row('Contacto', '${unit!.ownerEmail} · ${unit!.ownerPhone}'),
            if (unit!.occupancyType == OccupancyType.rented)
              _row(
                'Inmobiliaria',
                '${unit!.agencyName} · ${unit!.agencyPhone}',
              ),
            if (showPeople) ...[
              const Divider(height: 28),
              Text(
                'Personas autorizadas',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              if (unit!.authorizedPeople.isEmpty)
                const Text('No hay personas adicionales registradas.'),
              ...unit!.authorizedPeople.map(
                (person) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    person.entryAuthorized
                        ? Icons.verified_user_outlined
                        : Icons.block_outlined,
                  ),
                  title: Text(person.name),
                  subtitle: Text(
                    '${person.relationship} · ${person.documentType.label} ${person.documentNumber} · ${person.age} años',
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _row(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 120,
          child: Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        Expanded(child: Text(value)),
      ],
    ),
  );
}
