import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../app/config/app_config.dart';
import '../data/administration_repository.dart';
import '../data/device_registration_service.dart';
import '../domain/administration_models.dart';
import 'module_page.dart';
import 'property_page.dart';

class WorkspacePage extends StatefulWidget {
  const WorkspacePage({
    required this.user,
    required this.repository,
    super.key,
  });

  final User user;
  final AdministrationRepository repository;

  @override
  State<WorkspacePage> createState() => _WorkspacePageState();
}

class _WorkspacePageState extends State<WorkspacePage> {
  String _module = 'home';
  String? _selectedCommunityId;
  late final Future<bool> _isSystemAdmin;
  bool _resettingDemo = false;

  @override
  void initState() {
    super.initState();
    _isSystemAdmin = widget.user
        .getIdTokenResult()
        .then((token) => token.claims?['systemAdmin'] == true)
        .catchError((_) => false);
    DeviceRegistrationService().register(widget.user).catchError((_) {
      // La disponibilidad de FCM/Firestore no bloquea el acceso a datos en caché.
    });
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Membership>>(
      stream: widget.repository.watchMemberships(widget.user.uid),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _MessageScaffold(
            icon: Icons.cloud_off,
            title: 'No fue posible consultar tus conjuntos',
            message: '${snapshot.error}',
          );
        }
        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final memberships = snapshot.data!;
        if (memberships.isEmpty) {
          return _MessageScaffold(
            icon: Icons.person_search,
            title: 'Usuario sin acceso asignado',
            message:
                'La cuenta está autenticada, pero aún no pertenece a un conjunto. '
                'Solicita al administrador que cree la membresía para ${widget.user.email}.',
          );
        }
        if (AppConfig.isDedicatedCommunity &&
            !memberships.any(
              (item) => item.communityId == AppConfig.communityId,
            )) {
          return const _MessageScaffold(
            icon: Icons.lock_outline,
            title: 'No tienes acceso a este conjunto',
            message:
                'Tu cuenta es válida, pero no tiene una membresía activa para este portal.',
          );
        }
        final selected = memberships.firstWhere(
          (item) =>
              item.communityId ==
              (AppConfig.isDedicatedCommunity
                  ? AppConfig.communityId
                  : _selectedCommunityId),
          orElse: () => memberships.first,
        );
        return _shell(memberships, selected);
      },
    );
  }

  Widget _shell(List<Membership> memberships, Membership selected) {
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final navigation = _Navigation(
      selectedModule: _module,
      membership: selected,
      onSelected: (value) => setState(() => _module = value),
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(selected.communityName),
        actions: [
          if (!AppConfig.isDedicatedCommunity && memberships.length > 1)
            DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: selected.communityId,
                items: memberships
                    .map(
                      (item) => DropdownMenuItem(
                        value: item.communityId,
                        child: Text(item.communityName),
                      ),
                    )
                    .toList(),
                onChanged: (value) => setState(() {
                  _selectedCommunityId = value;
                  _module = 'home';
                }),
              ),
            ),
          const SizedBox(width: 8),
          if (selected.communityId == 'demo-residencial')
            FutureBuilder<bool>(
              future: _isSystemAdmin,
              builder: (context, snapshot) => snapshot.data == true
                  ? IconButton(
                      tooltip: 'Restablecer datos del demo',
                      onPressed: _resettingDemo
                          ? null
                          : () => _resetDemo(context),
                      icon: _resettingDemo
                          ? const SizedBox.square(
                              dimension: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.restart_alt),
                    )
                  : const SizedBox.shrink(),
            ),
          IconButton(
            tooltip: 'Cerrar sesión',
            onPressed: FirebaseAuth.instance.signOut,
            icon: const Icon(Icons.logout),
          ),
          const SizedBox(width: 8),
        ],
      ),
      drawer: wide ? null : Drawer(child: SafeArea(child: navigation)),
      body: Row(
        children: [
          if (wide) SizedBox(width: 260, child: navigation),
          if (wide) const VerticalDivider(width: 1),
          Expanded(child: _content(selected)),
        ],
      ),
    );
  }

  Widget _content(Membership membership) {
    if (_module == 'property') {
      return PropertyPage(
        membership: membership,
        repository: widget.repository,
      );
    }
    if (_module == 'home') return _Dashboard(membership: membership);
    if (!canAccessModule(membership, _module)) {
      return const _MessagePanel(
        icon: Icons.lock_outline,
        title: 'Acceso restringido',
        message: 'Tu rol no tiene permiso para consultar este módulo.',
      );
    }
    final definition = administrationModules.firstWhere(
      (item) => item.key == _module,
    );
    return ModulePage(
      definition: definition,
      membership: membership,
      repository: widget.repository,
    );
  }

  Future<void> _resetDemo(BuildContext context) async {
    final controller = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Restablecer demo'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Se reemplazarán todos los datos del conjunto demo. Las cuentas de usuario no se eliminarán.',
            ),
            const SizedBox(height: 16),
            const Text('Escribe RESTABLECER DEMO para confirmar.'),
            const SizedBox(height: 8),
            TextField(controller: controller, autofocus: true),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(
              dialogContext,
              controller.text.trim() == 'RESTABLECER DEMO',
            ),
            child: const Text('Restablecer'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (confirmed != true || !mounted) return;
    setState(() => _resettingDemo = true);
    try {
      final result = await widget.repository.resetDemo();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Demo restablecido: ${result['documents']} registros.'),
        ),
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(friendlyFirebaseError(error))));
    } finally {
      if (mounted) setState(() => _resettingDemo = false);
    }
  }
}

class _Navigation extends StatelessWidget {
  const _Navigation({
    required this.selectedModule,
    required this.membership,
    required this.onSelected,
  });

  final String selectedModule;
  final Membership membership;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        ListTile(
          leading: const Icon(Icons.dashboard_outlined),
          title: const Text('Resumen'),
          selected: selectedModule == 'home',
          onTap: () => onSelected('home'),
        ),
        for (final module in administrationModules)
          if (canAccessModule(membership, module.key))
            ListTile(
              leading: Icon(_icon(module.key)),
              title: Text(module.label),
              selected: selectedModule == module.key,
              onTap: () => onSelected(module.key),
            ),
      ],
    );
  }

  IconData _icon(String key) => switch (key) {
    'property' => Icons.account_tree_outlined,
    'users' => Icons.people_outline,
    'organization' => Icons.corporate_fare_outlined,
    'finance' => Icons.account_balance_wallet_outlined,
    'board' => Icons.groups_outlined,
    'events' => Icons.event_outlined,
    'inventory' => Icons.inventory_2_outlined,
    'payments' => Icons.payments_outlined,
    _ => Icons.widgets_outlined,
  };
}

class _Dashboard extends StatelessWidget {
  const _Dashboard({required this.membership});

  final Membership membership;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text('Resumen', style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 4),
        Text('Roles activos: ${membership.roles.join(', ')}'),
        const SizedBox(height: 24),
        Wrap(
          spacing: 16,
          runSpacing: 16,
          children: administrationModules
              .where((module) => canAccessModule(membership, module.key))
              .map(
                (module) => SizedBox(
                  width: 280,
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            module.label,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 8),
                          Text(module.description),
                        ],
                      ),
                    ),
                  ),
                ),
              )
              .toList(),
        ),
      ],
    );
  }
}

class _MessagePanel extends StatelessWidget {
  const _MessagePanel({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56),
            const SizedBox(height: 12),
            Text(title, style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

class _MessageScaffold extends StatelessWidget {
  const _MessageScaffold({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            onPressed: FirebaseAuth.instance.signOut,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 64),
                const SizedBox(height: 16),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 8),
                Text(message, textAlign: TextAlign.center),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
