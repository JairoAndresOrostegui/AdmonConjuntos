import 'package:flutter/material.dart';

import '../data/app_repository.dart';
import '../models/domain_models.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({
    super.key,
    required this.repository,
    required this.currentUser,
    required this.onChanged,
    required this.onLogout,
  });

  final AppRepository repository;
  final ResidentUser currentUser;
  final VoidCallback onChanged;
  final VoidCallback onLogout;

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  int selectedIndex = 0;

  static const destinations = [
    NavigationDestination(
      icon: Icon(Icons.dashboard_outlined),
      selectedIcon: Icon(Icons.dashboard),
      label: 'Resumen',
    ),
    NavigationDestination(
      icon: Icon(Icons.people_outline),
      selectedIcon: Icon(Icons.people),
      label: 'Usuarios',
    ),
    NavigationDestination(
      icon: Icon(Icons.home_work_outlined),
      selectedIcon: Icon(Icons.home_work),
      label: 'Propiedades',
    ),
    NavigationDestination(
      icon: Icon(Icons.settings_outlined),
      selectedIcon: Icon(Icons.settings),
      label: 'Configuración',
    ),
    NavigationDestination(
      icon: Icon(Icons.history_outlined),
      selectedIcon: Icon(Icons.history),
      label: 'Auditoría',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 920;
    final showUserName = MediaQuery.sizeOf(context).width >= 650;
    final pages = [
      _Overview(repository: widget.repository, currentUser: widget.currentUser),
      _UsersView(repository: widget.repository, onChanged: _changed),
      _PropertiesView(repository: widget.repository, onChanged: _changed),
      _ConfigView(repository: widget.repository, onChanged: _changed),
      _AuditView(repository: widget.repository),
    ];
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.repository.config.name),
            Text(
              'Panel administrativo',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        actions: [
          if (showUserName)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Center(child: Text(widget.currentUser.fullName)),
            ),
          IconButton(
            tooltip: 'Cerrar sesión',
            onPressed: widget.onLogout,
            icon: const Icon(Icons.logout_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Row(
        children: [
          if (wide)
            NavigationRail(
              selectedIndex: selectedIndex,
              labelType: NavigationRailLabelType.all,
              onDestinationSelected: (value) =>
                  setState(() => selectedIndex = value),
              leading: const Padding(
                padding: EdgeInsets.only(bottom: 16),
                child: CircleAvatar(child: Icon(Icons.holiday_village_rounded)),
              ),
              destinations: destinations
                  .map(
                    (item) => NavigationRailDestination(
                      icon: item.icon,
                      selectedIcon: item.selectedIcon,
                      label: Text(item.label),
                    ),
                  )
                  .toList(),
            ),
          Expanded(
            child: IndexedStack(index: selectedIndex, children: pages),
          ),
        ],
      ),
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: selectedIndex,
              onDestinationSelected: (value) =>
                  setState(() => selectedIndex = value),
              destinations: destinations,
            ),
    );
  }

  void _changed() {
    setState(() {});
    widget.onChanged();
  }
}

class _AuditView extends StatelessWidget {
  const _AuditView({required this.repository});

  final AppRepository repository;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      _SectionHeader(
        title: 'Auditoría',
        subtitle: 'Últimos 100 inicios de sesión y cambios administrativos',
        actionLabel: 'Registro automático',
        actionIcon: Icons.verified_user_outlined,
        onAction: () {},
      ),
      Expanded(
        child: repository.auditLogs.isEmpty
            ? const Center(child: Text('Todavía no hay eventos registrados.'))
            : ListView.builder(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                itemCount: repository.auditLogs.length,
                itemBuilder: (context, index) {
                  final log = repository.auditLogs[index];
                  return Card(
                    child: ListTile(
                      leading: CircleAvatar(
                        child: Icon(
                          log.action == 'login'
                              ? Icons.login_rounded
                              : Icons.edit_note_rounded,
                        ),
                      ),
                      title: Text(log.summary),
                      subtitle: Text(
                        '${log.actorName} · ${log.action} · ${log.entityType}\n${_dateTimeText(log.createdAt)}',
                      ),
                    ),
                  );
                },
              ),
      ),
    ],
  );
}

class _Overview extends StatelessWidget {
  const _Overview({required this.repository, required this.currentUser});
  final AppRepository repository;
  final ResidentUser currentUser;

  @override
  Widget build(BuildContext context) {
    final occupied = repository.units
        .where((unit) => unit.occupancyType != OccupancyType.vacant)
        .length;
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(
          'Hola, ${currentUser.firstName}',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 6),
        const Text('Estos son los datos actuales guardados en Firebase.'),
        const SizedBox(height: 22),
        Wrap(
          spacing: 16,
          runSpacing: 16,
          children: [
            _Metric(
              label: 'Usuarios activos',
              value: '${repository.users.where((user) => user.active).length}',
              icon: Icons.people_rounded,
            ),
            _Metric(
              label: repository.config.propertyKind.label,
              value: '${repository.units.length}',
              icon: Icons.home_work_rounded,
            ),
            _Metric(
              label: 'Unidades ocupadas',
              value: '$occupied',
              icon: Icons.key_rounded,
            ),
            _Metric(
              label: 'Miembros de junta',
              value:
                  '${repository.users.where((user) => user.role == UserRole.boardMember).length}',
              icon: Icons.groups_rounded,
            ),
          ],
        ),
        const SizedBox(height: 22),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Alcance de esta versión',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Login por roles, administración de usuarios, estructura del conjunto, propiedades, propietarios, ocupación, inmobiliaria y personas autorizadas. Los cambios se guardan en Firebase y permanecen disponibles al cerrar sesión.',
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value, required this.icon});
  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Card(
    child: SizedBox(
      width: 230,
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Row(
          children: [
            CircleAvatar(radius: 24, child: Icon(icon)),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(value, style: Theme.of(context).textTheme.headlineSmall),
                  Text(label),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _UsersView extends StatefulWidget {
  const _UsersView({required this.repository, required this.onChanged});
  final AppRepository repository;
  final VoidCallback onChanged;

  @override
  State<_UsersView> createState() => _UsersViewState();
}

class _UsersViewState extends State<_UsersView> {
  String query = '';
  UserRole? roleFilter;

  @override
  Widget build(BuildContext context) {
    final normalized = query.toLowerCase();
    final users = widget.repository.users.where((user) {
      final matchesQuery =
          user.fullName.toLowerCase().contains(normalized) ||
          user.email.toLowerCase().contains(normalized) ||
          user.documentNumber.toLowerCase().contains(normalized);
      return matchesQuery && (roleFilter == null || user.role == roleFilter);
    }).toList();
    return Column(
      children: [
        _SectionHeader(
          title: 'Usuarios',
          subtitle: '${users.length} registros visibles',
          actionLabel: 'Nuevo usuario',
          actionIcon: Icons.person_add_alt_1,
          onAction: () => _editUser(),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              SizedBox(
                width: 340,
                child: TextField(
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    labelText: 'Buscar por nombre, correo o documento',
                  ),
                  onChanged: (value) => setState(() => query = value),
                ),
              ),
              SizedBox(
                width: 230,
                child: DropdownButtonFormField<UserRole?>(
                  initialValue: roleFilter,
                  decoration: const InputDecoration(labelText: 'Filtrar rol'),
                  items: [
                    const DropdownMenuItem(
                      value: null,
                      child: Text('Todos los roles'),
                    ),
                    ...UserRole.values.map(
                      (role) => DropdownMenuItem(
                        value: role,
                        child: Text(role.label),
                      ),
                    ),
                  ],
                  onChanged: (value) => setState(() => roleFilter = value),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: users.isEmpty
              ? const Center(
                  child: Text('No hay usuarios que coincidan con la búsqueda.'),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
                  itemCount: users.length,
                  itemBuilder: (context, index) => _userCard(users[index]),
                ),
        ),
      ],
    );
  }

  Widget _userCard(ResidentUser user) {
    final unit = widget.repository.unitById(user.unitId);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 12,
        ),
        leading: CircleAvatar(child: Text(user.firstName.substring(0, 1))),
        title: Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              user.fullName,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            _Tag(user.role.label),
            _Tag(user.active ? 'Activo' : 'Inactivo', danger: !user.active),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            '${user.email} · ${user.documentType.label}: ${user.documentNumber}\n${user.residencyStatus.label} · ${unit == null ? user.externalAddress : widget.repository.unitDisplayName(unit)}${user.isPrimary ? ' · RESPONSABLE PRINCIPAL' : ''}',
          ),
        ),
        trailing: Wrap(
          children: [
            IconButton(
              tooltip: 'Editar',
              onPressed: () => _editUser(user),
              icon: const Icon(Icons.edit_outlined),
            ),
            IconButton(
              tooltip: user.active ? 'Desactivar' : 'Activar',
              onPressed: () async {
                try {
                  await widget.repository.saveUser(
                    user.copyWith(active: !user.active),
                  );
                  widget.onChanged();
                } on AuthFailure catch (failure) {
                  if (mounted) {
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text(failure.message)));
                  }
                }
              },
              icon: Icon(
                user.active ? Icons.person_off_outlined : Icons.person_outline,
              ),
            ),
            IconButton(
              tooltip: 'Eliminar permanentemente',
              onPressed: () => _deleteUser(user),
              icon: const Icon(Icons.delete_outline),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editUser([ResidentUser? user]) async {
    final result = await showDialog<UserFormResult>(
      context: context,
      builder: (_) =>
          UserFormDialog(repository: widget.repository, initialUser: user),
    );
    if (result != null) {
      try {
        await widget.repository.saveUser(
          result.user,
          initialPassword: result.initialPassword,
        );
        widget.onChanged();
      } on AuthFailure catch (failure) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(failure.message)));
        }
      }
    }
  }

  Future<void> _deleteUser(ResidentUser user) async {
    final confirmed = await _confirm(
      context,
      'Eliminar usuario',
      '¿Deseas eliminar permanentemente a ${user.fullName}?',
    );
    if (confirmed && mounted) {
      try {
        final deleted = await widget.repository.deleteUser(user.id);
        widget.onChanged();
        if (!deleted && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Debe permanecer al menos un administrador activo.',
              ),
            ),
          );
        }
      } on AuthFailure catch (failure) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(failure.message)));
        }
      }
    }
  }
}

class _PropertiesView extends StatefulWidget {
  const _PropertiesView({required this.repository, required this.onChanged});
  final AppRepository repository;
  final VoidCallback onChanged;

  @override
  State<_PropertiesView> createState() => _PropertiesViewState();
}

class _PropertiesViewState extends State<_PropertiesView> {
  String query = '';

  @override
  Widget build(BuildContext context) {
    final units = widget.repository.units.where((unit) {
      final text =
          '${widget.repository.unitDisplayName(unit)} ${unit.ownerName}'
              .toLowerCase();
      return text.contains(query.toLowerCase());
    }).toList();
    return Column(
      children: [
        _SectionHeader(
          title: 'Propiedades',
          subtitle:
              'Unidades habitables creadas desde el árbol de configuración',
          actionLabel: 'Se crean en Configuración',
          actionIcon: Icons.account_tree_outlined,
          onAction: () => ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Crea la propiedad como hoja del árbol en Configuración.',
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
          child: TextField(
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              labelText: 'Buscar dirección o propietario',
            ),
            onChanged: (value) => setState(() => query = value),
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
            itemCount: units.length,
            itemBuilder: (context, index) => _unitCard(units[index]),
          ),
        ),
      ],
    );
  }

  Widget _unitCard(ResidentialUnit unit) {
    final unitUsers = widget.repository.users
        .where((user) => user.unitId == unit.id)
        .toList();
    final linkedUsers = unitUsers.length;
    final primary = unitUsers.where((user) => user.isPrimary).firstOrNull;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ExpansionTile(
        leading: const CircleAvatar(child: Icon(Icons.home_rounded)),
        title: Text(
          widget.repository.unitDisplayName(unit),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          '${unit.occupancyType.label} · Propietario: ${unit.ownerName}',
        ),
        trailing: _Tag(
          '${unit.authorizedPeople.length + linkedUsers} personas',
        ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Divider(),
                _InfoRow(
                  label: 'Documento propietario',
                  value: unit.ownerDocument,
                ),
                _InfoRow(
                  label: 'Contacto propietario',
                  value: '${unit.ownerPhone} · ${unit.ownerEmail}',
                ),
                if (unit.occupancyType == OccupancyType.rented)
                  _InfoRow(
                    label: 'Inmobiliaria',
                    value: '${unit.agencyName} · ${unit.agencyPhone}',
                  ),
                _InfoRow(label: 'Usuarios vinculados', value: '$linkedUsers'),
                _InfoRow(
                  label: 'Responsable principal',
                  value: primary?.fullName ?? 'SIN RESPONSABLE PRINCIPAL',
                ),
                if (primary == null)
                  const Card(
                    color: Color(0xFFFFF1D6),
                    child: Padding(
                      padding: EdgeInsets.all(12),
                      child: Row(
                        children: [
                          Icon(Icons.warning_amber_rounded),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Marca un usuario principal para recibos, novedades y comunicaciones de portería.',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                _InfoRow(
                  label: 'Personas autorizadas',
                  value: unit.authorizedPeople.isEmpty
                      ? 'Ninguna'
                      : unit.authorizedPeople
                            .map(
                              (person) =>
                                  '${person.name} (${person.relationship}, ${person.age} años)',
                            )
                            .join(', '),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => _editUnit(unit),
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('Editar propiedad'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _manageUsers(unit),
                      icon: const Icon(Icons.group_outlined),
                      label: const Text('Gestionar usuarios'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _managePeople(unit),
                      icon: const Icon(Icons.badge_outlined),
                      label: const Text('Autorizados'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _deleteUnit(unit),
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Eliminar'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _editUnit([ResidentialUnit? unit]) async {
    final result = await showDialog<ResidentialUnit>(
      context: context,
      builder: (_) =>
          UnitFormDialog(repository: widget.repository, initialUnit: unit),
    );
    if (result != null) {
      await widget.repository.saveUnit(result);
      widget.onChanged();
    }
  }

  Future<void> _managePeople(ResidentialUnit unit) async {
    final result = await showDialog<List<AuthorizedPerson>>(
      context: context,
      builder: (_) =>
          AuthorizedPeopleDialog(repository: widget.repository, unit: unit),
    );
    if (result != null) {
      await widget.repository.saveUnit(unit.copyWith(authorizedPeople: result));
      widget.onChanged();
    }
  }

  Future<void> _manageUsers(ResidentialUnit unit) async {
    await showDialog<void>(
      context: context,
      builder: (_) =>
          UnitUsersDialog(repository: widget.repository, unit: unit),
    );
    widget.onChanged();
    if (mounted) setState(() {});
  }

  Future<void> _deleteUnit(ResidentialUnit unit) async {
    final confirmed = await _confirm(
      context,
      'Eliminar propiedad',
      'Solo se puede eliminar si no tiene usuarios vinculados.',
    );
    if (!confirmed || !mounted) return;
    final deleted = await widget.repository.deleteUnit(unit.id);
    widget.onChanged();
    if (!deleted && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'No se puede eliminar: hay usuarios vinculados a esta propiedad.',
          ),
        ),
      );
    }
  }
}

class _ConfigView extends StatefulWidget {
  const _ConfigView({required this.repository, required this.onChanged});
  final AppRepository repository;
  final VoidCallback onChanged;

  @override
  State<_ConfigView> createState() => _ConfigViewState();
}

class _ConfigViewState extends State<_ConfigView> {
  final formKey = GlobalKey<FormState>();
  late final TextEditingController name;
  late final TextEditingController nit;
  late final TextEditingController address;
  late final TextEditingController city;
  late final TextEditingController groupLabel;
  late final TextEditingController unitLabel;
  late PropertyKind kind;

  @override
  void initState() {
    super.initState();
    final config = widget.repository.config;
    name = TextEditingController(text: config.name);
    nit = TextEditingController(text: config.nit);
    address = TextEditingController(text: config.address);
    city = TextEditingController(text: config.city);
    groupLabel = TextEditingController(text: config.groupLabel);
    unitLabel = TextEditingController(text: config.unitLabel);
    kind = config.propertyKind;
  }

  @override
  void dispose() {
    for (final controller in [
      name,
      nit,
      address,
      city,
      groupLabel,
      unitLabel,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(24),
    children: [
      Text(
        'Configuración del conjunto',
        style: Theme.of(context).textTheme.headlineMedium,
      ),
      const SizedBox(height: 6),
      const Text(
        'Crea uno o varios árboles: conjunto, sector, torre, interior, planta, manzana y sus propiedades.',
      ),
      const SizedBox(height: 20),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: formKey,
            child: Column(
              children: [
                _twoFields(
                  _field(name, 'Nombre del conjunto'),
                  _field(nit, 'NIT'),
                ),
                const SizedBox(height: 14),
                _twoFields(
                  _field(address, 'Dirección'),
                  _field(city, 'Ciudad'),
                ),
                const SizedBox(height: 14),
                _twoFields(
                  DropdownButtonFormField<PropertyKind>(
                    initialValue: kind,
                    decoration: const InputDecoration(
                      labelText: 'Tipo de propiedad',
                    ),
                    items: PropertyKind.values
                        .map(
                          (value) => DropdownMenuItem(
                            value: value,
                            child: Text(value.label),
                          ),
                        )
                        .toList(),
                    onChanged: (value) => setState(() => kind = value!),
                  ),
                  const SizedBox.shrink(),
                ),
                const SizedBox(height: 14),
                _twoFields(
                  _field(groupLabel, 'Agrupación (ej. Manzana o Torre)'),
                  _field(unitLabel, 'Unidad (ej. Casa o Apartamento)'),
                ),
                const SizedBox(height: 22),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton.icon(
                    onPressed: _save,
                    icon: const Icon(Icons.save_outlined),
                    label: const Text('Guardar configuración'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      const SizedBox(height: 20),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Estructura jerárquica',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Puedes tener múltiples raíces y cualquier cantidad de niveles. Marca como propiedad únicamente las hojas habitables.',
                        ),
                      ],
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: () => _editNode(),
                    icon: const Icon(Icons.account_tree_outlined),
                    label: const Text('Nueva raíz'),
                  ),
                ],
              ),
              const Divider(height: 28),
              if (widget.repository.structureNodes.isEmpty)
                const Text('Aún no se ha creado la estructura del conjunto.'),
              ..._nodesAt(null).map((node) => _nodeTile(node, 0)),
            ],
          ),
        ),
      ),
    ],
  );

  List<StructureNode> _nodesAt(String? parentId) {
    final nodes = widget.repository.structureNodes
        .where((node) => node.parentId == parentId)
        .toList();
    nodes.sort(
      (a, b) => a.sortOrder != b.sortOrder
          ? a.sortOrder.compareTo(b.sortOrder)
          : a.name.compareTo(b.name),
    );
    return nodes;
  }

  Widget _nodeTile(StructureNode node, int depth) => Padding(
    padding: EdgeInsets.only(left: depth * 24.0),
    child: Column(
      children: [
        ListTile(
          leading: Icon(
            node.isProperty ? Icons.home_outlined : Icons.account_tree_outlined,
          ),
          title: Text('${node.typeLabel} ${node.name}'),
          subtitle: node.isProperty
              ? const Text('Propiedad gestionable')
              : Text('${_nodesAt(node.id).length} subdivisiones directas'),
          trailing: Wrap(
            children: [
              if (!node.isProperty)
                IconButton(
                  tooltip: 'Agregar subdivisión',
                  onPressed: () => _editNode(parentId: node.id),
                  icon: const Icon(Icons.add_circle_outline),
                ),
              IconButton(
                tooltip: 'Editar nodo',
                onPressed: () => _editNode(initial: node),
                icon: const Icon(Icons.edit_outlined),
              ),
              IconButton(
                tooltip: 'Eliminar nodo',
                onPressed: () => _deleteNode(node),
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
        ),
        ..._nodesAt(node.id).map((child) => _nodeTile(child, depth + 1)),
      ],
    ),
  );

  Future<void> _editNode({String? parentId, StructureNode? initial}) async {
    final node = await showDialog<StructureNode>(
      context: context,
      builder: (_) => StructureNodeFormDialog(
        repository: widget.repository,
        parentId: parentId,
        initialNode: initial,
      ),
    );
    if (node == null) return;
    await widget.repository.saveStructureNode(node);
    if (!mounted) return;
    setState(() {});
    widget.onChanged();
  }

  Future<void> _deleteNode(StructureNode node) async {
    final confirmed = await _confirm(
      context,
      'Eliminar ${node.typeLabel} ${node.name}',
      'Solo se puede eliminar si no tiene subdivisiones ni usuarios vinculados.',
    );
    if (!confirmed) return;
    final deleted = await widget.repository.deleteStructureNode(node.id);
    if (!mounted) return;
    setState(() {});
    widget.onChanged();
    if (!deleted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('El nodo todavía tiene elementos vinculados.'),
        ),
      );
    }
  }

  Widget _field(TextEditingController controller, String label) =>
      TextFormField(
        controller: controller,
        decoration: InputDecoration(labelText: label),
        validator: _required,
      );

  Future<void> _save() async {
    if (!formKey.currentState!.validate()) return;
    await widget.repository.saveConfig(
      widget.repository.config.copyWith(
        name: name.text.trim(),
        nit: nit.text.trim(),
        address: address.text.trim(),
        city: city.text.trim(),
        propertyKind: kind,
        groupLabel: groupLabel.text.trim(),
        unitLabel: unitLabel.text.trim(),
      ),
    );
    if (!mounted) return;
    widget.onChanged();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Configuración guardada en Firebase.')),
    );
  }
}

class StructureNodeFormDialog extends StatefulWidget {
  const StructureNodeFormDialog({
    super.key,
    required this.repository,
    this.parentId,
    this.initialNode,
  });

  final AppRepository repository;
  final String? parentId;
  final StructureNode? initialNode;

  @override
  State<StructureNodeFormDialog> createState() =>
      _StructureNodeFormDialogState();
}

class _StructureNodeFormDialogState extends State<StructureNodeFormDialog> {
  final formKey = GlobalKey<FormState>();
  late final TextEditingController typeLabel;
  late final TextEditingController name;
  late final TextEditingController order;
  late String? parentId;
  late bool isProperty;

  @override
  void initState() {
    super.initState();
    final node = widget.initialNode;
    typeLabel = TextEditingController(text: node?.typeLabel ?? 'Torre');
    name = TextEditingController(text: node?.name ?? '');
    order = TextEditingController(text: '${node?.sortOrder ?? 0}');
    parentId = node?.parentId ?? widget.parentId;
    isProperty = node?.isProperty ?? false;
  }

  @override
  void dispose() {
    typeLabel.dispose();
    name.dispose();
    order.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.initialNode == null ? 'Nuevo nivel' : 'Editar nivel'),
    content: SizedBox(
      width: 560,
      child: Form(
        key: formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String?>(
              initialValue: parentId,
              decoration: const InputDecoration(labelText: 'Nodo padre'),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('Raíz independiente'),
                ),
                ...widget.repository.structureNodes
                    .where(_canBeParent)
                    .map(
                      (node) => DropdownMenuItem<String?>(
                        value: node.id,
                        child: Text(widget.repository.structurePath(node.id)),
                      ),
                    ),
              ],
              onChanged: (value) => setState(() => parentId = value),
            ),
            const SizedBox(height: 14),
            _twoFields(
              TextFormField(
                controller: typeLabel,
                decoration: const InputDecoration(
                  labelText: 'Denominación (Torre, Interior, Planta...)',
                ),
                validator: _required,
              ),
              TextFormField(
                controller: name,
                decoration: const InputDecoration(labelText: 'Nombre o número'),
                validator: _required,
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: order,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Orden de visualización',
              ),
              validator: (value) => int.tryParse(value ?? '') == null
                  ? 'Ingresa un número'
                  : null,
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Este nodo es una propiedad habitable'),
              subtitle: const Text(
                'Al activarlo se crea automáticamente su ficha en Propiedades.',
              ),
              value: isProperty,
              onChanged: widget.initialNode == null
                  ? (value) => setState(() => isProperty = value)
                  : null,
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: () {
          if (!formKey.currentState!.validate()) return;
          Navigator.pop(
            context,
            StructureNode(
              id: widget.initialNode?.id ?? widget.repository.nextId('NODE'),
              name: name.text.trim(),
              typeLabel: typeLabel.text.trim(),
              parentId: parentId,
              isProperty: isProperty,
              active: widget.initialNode?.active ?? true,
              sortOrder: int.parse(order.text),
            ),
          );
        },
        child: const Text('Guardar'),
      ),
    ],
  );

  bool _canBeParent(StructureNode candidate) {
    if (candidate.isProperty || candidate.id == widget.initialNode?.id) {
      return false;
    }
    final editedId = widget.initialNode?.id;
    final visited = <String>{};
    var current = candidate;
    while (visited.add(current.id)) {
      if (current.parentId == editedId) return false;
      final parent = widget.repository.structureNodeById(current.parentId);
      if (parent == null) break;
      current = parent;
    }
    return true;
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.subtitle,
    required this.actionLabel,
    required this.actionIcon,
    required this.onAction,
  });
  final String title;
  final String subtitle;
  final String actionLabel;
  final IconData actionIcon;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(24),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.headlineMedium),
              Text(subtitle),
            ],
          ),
        ),
        FilledButton.icon(
          onPressed: onAction,
          icon: Icon(actionIcon),
          label: Text(actionLabel),
        ),
      ],
    ),
  );
}

class _Tag extends StatelessWidget {
  const _Tag(this.text, {this.danger = false});
  final String text;
  final bool danger;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: danger
          ? Colors.red.shade50
          : Theme.of(context).colorScheme.secondaryContainer,
      borderRadius: BorderRadius.circular(99),
    ),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: danger ? Colors.red.shade800 : null,
      ),
    ),
  );
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 180,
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

Widget _twoFields(Widget first, Widget second) => LayoutBuilder(
  builder: (context, constraints) {
    if (constraints.maxWidth < 620) {
      return Column(children: [first, const SizedBox(height: 14), second]);
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: first),
        const SizedBox(width: 14),
        Expanded(child: second),
      ],
    );
  },
);

String? _required(String? value) =>
    value == null || value.trim().isEmpty ? 'Campo obligatorio' : null;

Future<bool> _confirm(
  BuildContext context,
  String title,
  String message,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirmar'),
          ),
        ],
      ),
    ) ??
    false;

class UserFormResult {
  const UserFormResult({required this.user, this.initialPassword});
  final ResidentUser user;
  final String? initialPassword;
}

class UnitUsersDialog extends StatefulWidget {
  const UnitUsersDialog({
    super.key,
    required this.repository,
    required this.unit,
  });

  final AppRepository repository;
  final ResidentialUnit unit;

  @override
  State<UnitUsersDialog> createState() => _UnitUsersDialogState();
}

class _UnitUsersDialogState extends State<UnitUsersDialog> {
  bool saving = false;

  List<ResidentUser> get users => widget.repository.users
      .where((user) => user.unitId == widget.unit.id)
      .toList();

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text('Usuarios · ${widget.repository.unitDisplayName(widget.unit)}'),
    content: SizedBox(
      width: 720,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              onPressed: saving ? null : () => _editUser(),
              icon: const Icon(Icons.person_add_alt_1),
              label: const Text('Crear usuario en esta propiedad'),
            ),
          ),
          const SizedBox(height: 12),
          if (users.isEmpty)
            const Padding(
              padding: EdgeInsets.all(28),
              child: Text('Esta propiedad no tiene usuarios vinculados.'),
            ),
          ...users.map(
            (user) => ListTile(
              leading: CircleAvatar(
                child: Text(user.firstName.substring(0, 1)),
              ),
              title: Text(user.fullName),
              subtitle: Text(
                '${user.residencyStatus.label}${user.isPrimary ? ' · RESPONSABLE PRINCIPAL' : ''}',
              ),
              trailing: Wrap(
                children: [
                  IconButton(
                    tooltip: user.isPrimary
                        ? 'Ya es el responsable principal'
                        : 'Marcar como responsable principal',
                    onPressed: saving || user.isPrimary
                        ? null
                        : () => _makePrimary(user),
                    icon: Icon(
                      user.isPrimary
                          ? Icons.star_rounded
                          : Icons.star_border_rounded,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Editar usuario',
                    onPressed: saving ? null : () => _editUser(user),
                    icon: const Icon(Icons.edit_outlined),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: saving ? null : () => Navigator.pop(context),
        child: const Text('Cerrar'),
      ),
    ],
  );

  Future<void> _editUser([ResidentUser? initial]) async {
    final result = await showDialog<UserFormResult>(
      context: context,
      builder: (_) => UserFormDialog(
        repository: widget.repository,
        initialUser: initial,
        initialUnitId: widget.unit.id,
      ),
    );
    if (result == null) return;
    await _save(
      () => widget.repository.saveUser(
        result.user,
        initialPassword: result.initialPassword,
      ),
    );
  }

  Future<void> _makePrimary(ResidentUser user) async {
    await _save(
      () => widget.repository.saveUser(user.copyWith(isPrimary: true)),
    );
  }

  Future<void> _save(Future<void> Function() action) async {
    setState(() => saving = true);
    try {
      await action();
      if (mounted) setState(() => saving = false);
    } on AuthFailure catch (failure) {
      if (!mounted) return;
      setState(() => saving = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(failure.message)));
    }
  }
}

class UserFormDialog extends StatefulWidget {
  const UserFormDialog({
    super.key,
    required this.repository,
    this.initialUser,
    this.initialUnitId,
  });
  final AppRepository repository;
  final ResidentUser? initialUser;
  final String? initialUnitId;

  @override
  State<UserFormDialog> createState() => _UserFormDialogState();
}

class _UserFormDialogState extends State<UserFormDialog> {
  final formKey = GlobalKey<FormState>();
  late final TextEditingController firstName,
      lastName,
      document,
      birthDate,
      email,
      phone,
      emergency,
      password,
      externalAddress,
      agencyName,
      agencyPhone;
  late DocumentType documentType;
  late UserRole role;
  late ResidencyStatus status;
  String? unitId;
  late bool active;
  late bool isPrimary;

  @override
  void initState() {
    super.initState();
    final user = widget.initialUser;
    firstName = TextEditingController(text: user?.firstName ?? '');
    lastName = TextEditingController(text: user?.lastName ?? '');
    document = TextEditingController(text: user?.documentNumber ?? '');
    birthDate = TextEditingController(
      text: user == null ? '' : _dateText(user.birthDate),
    );
    email = TextEditingController(text: user?.email ?? '');
    phone = TextEditingController(text: user?.phone ?? '');
    emergency = TextEditingController(text: user?.emergencyContact ?? '');
    password = TextEditingController(text: user == null ? 'Demo123*' : '');
    externalAddress = TextEditingController(text: user?.externalAddress ?? '');
    agencyName = TextEditingController(text: user?.agencyName ?? '');
    agencyPhone = TextEditingController(text: user?.agencyPhone ?? '');
    documentType = user?.documentType ?? DocumentType.citizenshipId;
    role = user?.role ?? UserRole.resident;
    status = user?.residencyStatus ?? ResidencyStatus.residentOwner;
    unitId = user?.unitId ?? widget.initialUnitId;
    if (user == null && widget.repository.units.isNotEmpty) {
      unitId = widget.repository.units.first.id;
    }
    active = user?.active ?? true;
    isPrimary = user?.isPrimary ?? false;
  }

  @override
  void dispose() {
    for (final controller in [
      firstName,
      lastName,
      document,
      birthDate,
      email,
      phone,
      emergency,
      password,
      externalAddress,
      agencyName,
      agencyPhone,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      widget.initialUser == null ? 'Nuevo usuario' : 'Editar usuario',
    ),
    content: SizedBox(
      width: 720,
      child: Form(
        key: formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _twoFields(
                _input(firstName, 'Nombres'),
                _input(lastName, 'Apellidos'),
              ),
              const SizedBox(height: 14),
              _twoFields(
                DropdownButtonFormField<DocumentType>(
                  initialValue: documentType,
                  decoration: const InputDecoration(
                    labelText: 'Tipo de documento',
                  ),
                  items: DocumentType.values
                      .map(
                        (item) => DropdownMenuItem(
                          value: item,
                          child: Text(item.label),
                        ),
                      )
                      .toList(),
                  onChanged: (value) => documentType = value!,
                ),
                _input(
                  document,
                  'Número de documento',
                  validator: _documentValidator,
                ),
              ),
              const SizedBox(height: 14),
              _twoFields(
                _input(
                  birthDate,
                  'Fecha de nacimiento (AAAA-MM-DD)',
                  validator: _birthValidator,
                ),
                _input(phone, 'Teléfono'),
              ),
              const SizedBox(height: 14),
              _twoFields(
                _input(email, 'Correo', validator: _emailValidator),
                _input(emergency, 'Contacto de emergencia'),
              ),
              const SizedBox(height: 14),
              _twoFields(
                DropdownButtonFormField<UserRole>(
                  initialValue: role,
                  decoration: const InputDecoration(labelText: 'Rol'),
                  items: UserRole.values
                      .map(
                        (item) => DropdownMenuItem(
                          value: item,
                          child: Text(item.label),
                        ),
                      )
                      .toList(),
                  onChanged: (value) => setState(() {
                    role = value!;
                    if (role == UserRole.administrator) {
                      unitId = null;
                      status = ResidencyStatus.nonResidentOwner;
                    }
                  }),
                ),
                DropdownButtonFormField<ResidencyStatus>(
                  initialValue: status,
                  decoration: const InputDecoration(
                    labelText: 'Condición residencial',
                  ),
                  items: ResidencyStatus.values
                      .map(
                        (item) => DropdownMenuItem(
                          value: item,
                          child: Text(item.label),
                        ),
                      )
                      .toList(),
                  onChanged: (value) => setState(() {
                    status = value!;
                    if (status != ResidencyStatus.tenant) {
                      agencyName.clear();
                      agencyPhone.clear();
                    }
                  }),
                ),
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String?>(
                initialValue: unitId,
                decoration: const InputDecoration(
                  labelText: 'Vivienda del usuario',
                ),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('No pertenece al conjunto'),
                  ),
                  ...widget.repository.units.map(
                    (unit) => DropdownMenuItem(
                      value: unit.id,
                      child: Text(widget.repository.unitDisplayName(unit)),
                    ),
                  ),
                ],
                onChanged: (value) => setState(() {
                  unitId = value;
                  if (unitId == null) isPrimary = false;
                }),
              ),
              const SizedBox(height: 14),
              if (unitId == null)
                _input(externalAddress, 'Dirección de residencia externa'),
              if (unitId == null) const SizedBox(height: 14),
              if (status == ResidencyStatus.tenant) ...[
                _twoFields(
                  _input(agencyName, 'Nombre de la inmobiliaria'),
                  _input(agencyPhone, 'Número de la inmobiliaria'),
                ),
                const SizedBox(height: 14),
              ],
              _input(
                password,
                widget.initialUser == null
                    ? 'Contraseña inicial'
                    : 'Nueva contraseña (opcional)',
                validator: (value) {
                  if (widget.initialUser != null && (value?.isEmpty ?? true)) {
                    return null;
                  }
                  return value != null && value.length >= 8
                      ? null
                      : 'Mínimo 8 caracteres';
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Responsable principal de la propiedad'),
                subtitle: const Text(
                  'Recibirá comunicaciones de portería, recibos y novedades.',
                ),
                value: isPrimary,
                onChanged: unitId == null
                    ? null
                    : (value) => setState(() => isPrimary = value),
              ),
              if ((widget.initialUser?.history.isNotEmpty ?? false))
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: Text(
                    'Historial de cambios (${widget.initialUser!.history.length})',
                  ),
                  children: widget.initialUser!.history
                      .map(
                        (entry) => ListTile(
                          dense: true,
                          title: Text(entry.reason),
                          subtitle: Text(
                            '${_dateTimeText(entry.changedAt)}\n${entry.summary}',
                          ),
                        ),
                      )
                      .toList(),
                ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Usuario activo'),
                value: active,
                onChanged: (value) => setState(() => active = value),
              ),
            ],
          ),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(onPressed: _save, child: const Text('Guardar')),
    ],
  );

  Widget _input(
    TextEditingController controller,
    String label, {
    String? Function(String?)? validator,
    bool enabled = true,
  }) => TextFormField(
    controller: controller,
    enabled: enabled,
    decoration: InputDecoration(labelText: label),
    validator: validator ?? _required,
  );

  String? _emailValidator(String? value) {
    if (_required(value) != null ||
        !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value!.trim())) {
      return 'Correo inválido';
    }
    if (widget.repository.emailExists(
      value,
      exceptId: widget.initialUser?.id,
    )) {
      return 'Este correo ya existe';
    }
    return null;
  }

  String? _documentValidator(String? value) {
    if (_required(value) != null) return 'Campo obligatorio';
    if (widget.repository.documentExists(
      value!,
      exceptId: widget.initialUser?.id,
    )) {
      return 'Este documento ya existe';
    }
    return null;
  }

  String? _birthValidator(String? value) {
    final date = DateTime.tryParse(value ?? '');
    if (date == null) return 'Usa el formato AAAA-MM-DD';
    final today = DateTime.now();
    var age = today.year - date.year;
    if (today.month < date.month ||
        (today.month == date.month && today.day < date.day)) {
      age--;
    }
    if (age < 18 || age > 110) {
      return 'El usuario debe tener entre 18 y 110 años';
    }
    return null;
  }

  void _save() {
    if (!formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      UserFormResult(
        initialPassword: password.text.isEmpty ? null : password.text,
        user: ResidentUser(
          id: widget.initialUser?.id ?? widget.repository.nextId('PENDING'),
          firstName: firstName.text.trim(),
          lastName: lastName.text.trim(),
          documentType: documentType,
          documentNumber: document.text.trim(),
          birthDate: DateTime.parse(birthDate.text),
          email: email.text.trim().toLowerCase(),
          phone: phone.text.trim(),
          emergencyContact: emergency.text.trim(),
          role: role,
          residencyStatus: status,
          unitId: unitId,
          externalAddress: unitId == null ? externalAddress.text.trim() : '',
          agencyName: status == ResidencyStatus.tenant
              ? agencyName.text.trim()
              : '',
          agencyPhone: status == ResidencyStatus.tenant
              ? agencyPhone.text.trim()
              : '',
          isPrimary: unitId != null && isPrimary,
          history: widget.initialUser?.history ?? const [],
          active: active,
        ),
      ),
    );
  }
}

class UnitFormDialog extends StatefulWidget {
  const UnitFormDialog({super.key, required this.repository, this.initialUnit});
  final AppRepository repository;
  final ResidentialUnit? initialUnit;

  @override
  State<UnitFormDialog> createState() => _UnitFormDialogState();
}

class _UnitFormDialogState extends State<UnitFormDialog> {
  final formKey = GlobalKey<FormState>();
  late final TextEditingController group,
      number,
      ownerName,
      ownerDocument,
      ownerPhone,
      ownerEmail,
      agencyName,
      agencyPhone;
  late OccupancyType occupancy;
  late bool active;

  @override
  void initState() {
    super.initState();
    final unit = widget.initialUnit;
    group = TextEditingController(text: unit?.group ?? '');
    number = TextEditingController(text: unit?.number ?? '');
    ownerName = TextEditingController(text: unit?.ownerName ?? '');
    ownerDocument = TextEditingController(text: unit?.ownerDocument ?? '');
    ownerPhone = TextEditingController(text: unit?.ownerPhone ?? '');
    ownerEmail = TextEditingController(text: unit?.ownerEmail ?? '');
    agencyName = TextEditingController(text: unit?.agencyName ?? '');
    agencyPhone = TextEditingController(text: unit?.agencyPhone ?? '');
    occupancy = unit?.occupancyType ?? OccupancyType.ownerOccupied;
    active = unit?.active ?? true;
  }

  @override
  void dispose() {
    for (final controller in [
      group,
      number,
      ownerName,
      ownerDocument,
      ownerPhone,
      ownerEmail,
      agencyName,
      agencyPhone,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      widget.initialUnit == null ? 'Nueva propiedad' : 'Editar propiedad',
    ),
    content: SizedBox(
      width: 720,
      child: Form(
        key: formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.location_on_outlined),
                title: const Text('Ubicación en la estructura'),
                subtitle: Text(
                  widget.initialUnit == null
                      ? 'La propiedad debe crearse desde Configuración.'
                      : widget.repository.unitDisplayName(widget.initialUnit!),
                ),
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<OccupancyType>(
                initialValue: occupancy,
                decoration: const InputDecoration(
                  labelText: 'Estado de ocupación',
                ),
                items: OccupancyType.values
                    .map(
                      (item) => DropdownMenuItem(
                        value: item,
                        child: Text(item.label),
                      ),
                    )
                    .toList(),
                onChanged: (value) => setState(() => occupancy = value!),
              ),
              const SizedBox(height: 14),
              _twoFields(
                _input(ownerName, 'Nombre del propietario'),
                _input(ownerDocument, 'Documento del propietario'),
              ),
              const SizedBox(height: 14),
              _twoFields(
                _input(ownerPhone, 'Teléfono del propietario'),
                _input(
                  ownerEmail,
                  'Correo del propietario',
                  validator: _emailValidator,
                ),
              ),
              if (occupancy == OccupancyType.rented) ...[
                const SizedBox(height: 14),
                _twoFields(
                  _input(agencyName, 'Nombre de la inmobiliaria'),
                  _input(agencyPhone, 'Teléfono de la inmobiliaria'),
                ),
              ],
              if ((widget.initialUnit?.history.isNotEmpty ?? false))
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: Text(
                    'Historial de propietarios y ocupación (${widget.initialUnit!.history.length})',
                  ),
                  children: widget.initialUnit!.history
                      .map(
                        (entry) => ListTile(
                          dense: true,
                          title: Text(entry.reason),
                          subtitle: Text(
                            '${_dateTimeText(entry.changedAt)}\n${entry.summary}',
                          ),
                        ),
                      )
                      .toList(),
                ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Propiedad activa'),
                value: active,
                onChanged: (value) => setState(() => active = value),
              ),
            ],
          ),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(onPressed: _save, child: const Text('Guardar')),
    ],
  );

  Widget _input(
    TextEditingController controller,
    String label, {
    String? Function(String?)? validator,
  }) => TextFormField(
    controller: controller,
    decoration: InputDecoration(labelText: label),
    validator: validator ?? _required,
  );

  String? _emailValidator(String? value) {
    if (_required(value) != null ||
        !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value!.trim())) {
      return 'Correo inválido';
    }
    return null;
  }

  void _save() {
    if (!formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      ResidentialUnit(
        id: widget.initialUnit?.id ?? widget.repository.nextId('UNIT'),
        group: group.text.trim().toUpperCase(),
        number: number.text.trim(),
        occupancyType: occupancy,
        ownerName: ownerName.text.trim(),
        ownerDocument: ownerDocument.text.trim(),
        ownerPhone: ownerPhone.text.trim(),
        ownerEmail: ownerEmail.text.trim().toLowerCase(),
        agencyName: occupancy == OccupancyType.rented
            ? agencyName.text.trim()
            : '',
        agencyPhone: occupancy == OccupancyType.rented
            ? agencyPhone.text.trim()
            : '',
        authorizedPeople: widget.initialUnit?.authorizedPeople ?? [],
        structureNodeId: widget.initialUnit?.structureNodeId ?? '',
        history: widget.initialUnit?.history ?? const [],
        active: active,
      ),
    );
  }
}

class AuthorizedPeopleDialog extends StatefulWidget {
  const AuthorizedPeopleDialog({
    super.key,
    required this.repository,
    required this.unit,
  });
  final AppRepository repository;
  final ResidentialUnit unit;

  @override
  State<AuthorizedPeopleDialog> createState() => _AuthorizedPeopleDialogState();
}

class _AuthorizedPeopleDialogState extends State<AuthorizedPeopleDialog> {
  late List<AuthorizedPerson> people;

  @override
  void initState() {
    super.initState();
    people = [...widget.unit.authorizedPeople];
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Personas autorizadas'),
    content: SizedBox(
      width: 680,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              onPressed: _add,
              icon: const Icon(Icons.person_add_alt),
              label: const Text('Agregar'),
            ),
          ),
          const SizedBox(height: 10),
          Flexible(
            child: people.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(30),
                    child: Text('No hay personas autorizadas.'),
                  )
                : ListView.builder(
                    shrinkWrap: true,
                    itemCount: people.length,
                    itemBuilder: (context, index) {
                      final person = people[index];
                      return ListTile(
                        leading: Icon(
                          person.entryAuthorized
                              ? Icons.verified_user_outlined
                              : Icons.block_outlined,
                        ),
                        title: Text(person.name),
                        subtitle: Text(
                          '${person.relationship} · ${person.documentType.label} ${person.documentNumber} · ${person.age} años\n${person.phone}',
                        ),
                        trailing: IconButton(
                          tooltip: 'Quitar',
                          onPressed: () =>
                              setState(() => people.removeAt(index)),
                          icon: const Icon(Icons.delete_outline),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, people),
        child: const Text('Guardar lista'),
      ),
    ],
  );

  Future<void> _add() async {
    final person = await showDialog<AuthorizedPerson>(
      context: context,
      builder: (_) => _AuthorizedPersonForm(repository: widget.repository),
    );
    if (person != null) setState(() => people.add(person));
  }
}

class _AuthorizedPersonForm extends StatefulWidget {
  const _AuthorizedPersonForm({required this.repository});
  final AppRepository repository;

  @override
  State<_AuthorizedPersonForm> createState() => _AuthorizedPersonFormState();
}

class _AuthorizedPersonFormState extends State<_AuthorizedPersonForm> {
  final formKey = GlobalKey<FormState>();
  final name = TextEditingController(),
      document = TextEditingController(),
      birth = TextEditingController(),
      relationship = TextEditingController(),
      phone = TextEditingController();
  DocumentType documentType = DocumentType.citizenshipId;
  bool authorized = true;

  @override
  void dispose() {
    for (final controller in [name, document, birth, relationship, phone]) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Agregar persona'),
    content: SizedBox(
      width: 540,
      child: Form(
        key: formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: name,
                decoration: const InputDecoration(labelText: 'Nombre completo'),
                validator: _required,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<DocumentType>(
                initialValue: documentType,
                decoration: const InputDecoration(
                  labelText: 'Tipo de documento',
                ),
                items: DocumentType.values
                    .map(
                      (item) => DropdownMenuItem(
                        value: item,
                        child: Text(item.label),
                      ),
                    )
                    .toList(),
                onChanged: (value) => documentType = value!,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: document,
                decoration: const InputDecoration(
                  labelText: 'Número de documento',
                ),
                validator: _required,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: birth,
                decoration: const InputDecoration(
                  labelText: 'Fecha de nacimiento (AAAA-MM-DD)',
                ),
                validator: (value) => DateTime.tryParse(value ?? '') == null
                    ? 'Fecha inválida'
                    : null,
              ),
              const SizedBox(height: 12),
              _twoFields(
                TextFormField(
                  controller: relationship,
                  decoration: const InputDecoration(
                    labelText: 'Parentesco/relación',
                  ),
                  validator: _required,
                ),
                TextFormField(
                  controller: phone,
                  decoration: const InputDecoration(labelText: 'Teléfono'),
                  validator: _required,
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Autorizado para ingresar'),
                value: authorized,
                onChanged: (value) => setState(() => authorized = value),
              ),
            ],
          ),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(onPressed: _save, child: const Text('Agregar')),
    ],
  );

  void _save() {
    if (!formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      AuthorizedPerson(
        id: widget.repository.nextId('AUTH'),
        name: name.text.trim(),
        documentType: documentType,
        documentNumber: document.text.trim(),
        birthDate: DateTime.parse(birth.text),
        relationship: relationship.text.trim(),
        phone: phone.text.trim(),
        entryAuthorized: authorized,
      ),
    );
  }
}

String _dateText(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

String _dateTimeText(DateTime date) =>
    '${_dateText(date)} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
