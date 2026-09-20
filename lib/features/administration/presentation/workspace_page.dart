import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../app/config/app_config.dart';
import '../../../app/theme/app_theme.dart';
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
    DeviceRegistrationService().register(widget.user).catchError((_) {});
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Membership>>(
      stream: widget.repository.watchMemberships(widget.user.uid),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _MessageScaffold(
            icon: Icons.cloud_off_outlined,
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
            icon: Icons.person_search_outlined,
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
            icon: Icons.lock_outline_rounded,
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
        toolbarHeight: 68,
        titleSpacing: wide ? 24 : 0,
        title: Row(
          children: [
            if (wide) ...[
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppTheme.primarySoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.apartment_rounded,
                  size: 19,
                  color: AppTheme.primary,
                ),
              ),
              const SizedBox(width: 12),
            ],
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(selected.communityName, overflow: TextOverflow.ellipsis),
                  if (wide)
                    const Text(
                      'Plataforma de administración',
                      style: TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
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
                          : const Icon(Icons.restart_alt_rounded),
                    )
                  : const SizedBox.shrink(),
            ),
          IconButton(
            tooltip: 'Cerrar sesión',
            onPressed: FirebaseAuth.instance.signOut,
            icon: const Icon(Icons.logout_rounded),
          ),
          const SizedBox(width: 12),
        ],
      ),
      drawer: wide
          ? null
          : Drawer(
              width: 292,
              backgroundColor: AppTheme.white,
              child: SafeArea(child: navigation),
            ),
      body: Row(
        children: [
          if (wide)
            ColoredBox(
              color: AppTheme.white,
              child: SizedBox(width: 280, child: navigation),
            ),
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
        icon: Icons.lock_outline_rounded,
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
    return Column(
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 22, 20, 18),
          child: Row(
            children: [
              _SidebarLogo(),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'AdmonConjuntos',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.primary,
                      ),
                    ),
                    Text(
                      'Gestión residencial',
                      style: TextStyle(fontSize: 11, color: AppTheme.textMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(12, 18, 12, 12),
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(10, 0, 10, 8),
                child: Text(
                  'NAVEGACIÓN',
                  style: TextStyle(
                    fontSize: 10,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textMuted,
                  ),
                ),
              ),
              _NavTile(
                icon: Icons.grid_view_rounded,
                label: 'Resumen',
                selected: selectedModule == 'home',
                onTap: () => onSelected('home'),
              ),
              for (final module in administrationModules)
                if (canAccessModule(membership, module.key))
                  _NavTile(
                    icon: moduleIcon(module.key),
                    label: module.label,
                    selected: selectedModule == module.key,
                    onTap: () => onSelected(module.key),
                  ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.primarySurface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.border),
            ),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 18,
                  backgroundColor: AppTheme.primary,
                  child: Icon(
                    Icons.person_outline_rounded,
                    color: Colors.white,
                    size: 19,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Sesión activa',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        membership.roles.join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10,
                          color: AppTheme.textMuted,
                        ),
                      ),
                    ],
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

class _SidebarLogo extends StatelessWidget {
  const _SidebarLogo();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.primary, AppTheme.accent],
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Icon(Icons.domain_rounded, color: Colors.white, size: 22),
    );
  }
}

class _NavTile extends StatelessWidget {
  const _NavTile({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: ListTile(
        minTileHeight: 48,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        selectedTileColor: AppTheme.primarySoft,
        selectedColor: AppTheme.primary,
        iconColor: AppTheme.textMuted,
        textColor: AppTheme.textSecondary,
        leading: Icon(icon, size: 21),
        title: Text(
          label,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
        trailing: selected
            ? Container(
                width: 4,
                height: 18,
                decoration: BoxDecoration(
                  color: AppTheme.accent,
                  borderRadius: BorderRadius.circular(4),
                ),
              )
            : null,
        selected: selected,
        onTap: onTap,
      ),
    );
  }
}

class _Dashboard extends StatelessWidget {
  const _Dashboard({required this.membership});
  final Membership membership;

  @override
  Widget build(BuildContext context) {
    final modules = administrationModules
        .where((module) => canAccessModule(membership, module.key))
        .toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 40),
      children: [
        Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppTheme.primaryDark,
                AppTheme.primary,
                Color(0xFF235D69),
              ],
            ),
            borderRadius: BorderRadius.circular(22),
            boxShadow: const [
              BoxShadow(
                color: AppTheme.primaryShadow,
                blurRadius: 24,
                offset: Offset(0, 12),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'PANEL GENERAL',
                      style: TextStyle(
                        color: AppTheme.whiteMuted,
                        fontSize: 10,
                        letterSpacing: 1.4,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Todo tu conjunto, bajo control',
                      style: Theme.of(
                        context,
                      ).textTheme.headlineMedium?.copyWith(color: Colors.white),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Consulta la operación, los recursos y la información de tu comunidad desde un único espacio.',
                      style: TextStyle(color: AppTheme.whiteMuted, height: 1.5),
                    ),
                    const SizedBox(height: 18),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: membership.roles
                          .map(
                            (role) => Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.whiteFaint,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: AppTheme.whiteLine),
                              ),
                              child: Text(
                                role,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ),
              ),
              if (MediaQuery.sizeOf(context).width >= 760) ...[
                const SizedBox(width: 30),
                Container(
                  width: 108,
                  height: 108,
                  decoration: BoxDecoration(
                    color: AppTheme.whiteFaint,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: AppTheme.whiteLine),
                  ),
                  child: const Icon(
                    Icons.apartment_rounded,
                    color: Colors.white,
                    size: 54,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 30),
        Row(
          children: [
            Expanded(
              child: Text(
                'Módulos disponibles',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            ),
            Text(
              '${modules.length} módulos',
              style: const TextStyle(
                color: AppTheme.textMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        const Text('Accesos habilitados de acuerdo con tu perfil.'),
        const SizedBox(height: 18),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 1080
                ? 3
                : constraints.maxWidth >= 620
                ? 2
                : 1;
            final width =
                (constraints.maxWidth - (16 * (columns - 1))) / columns;
            return Wrap(
              spacing: 16,
              runSpacing: 16,
              children: modules
                  .map(
                    (module) => SizedBox(
                      width: width,
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(19),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 42,
                                    height: 42,
                                    decoration: BoxDecoration(
                                      color: AppTheme.primarySurface,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(
                                      moduleIcon(module.key),
                                      color: AppTheme.primary,
                                      size: 21,
                                    ),
                                  ),
                                  const Spacer(),
                                  const Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 18,
                                    color: AppTheme.textMuted,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              Text(
                                module.label,
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                module.description,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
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

IconData moduleIcon(String key) => switch (key) {
  'property' => Icons.account_tree_outlined,
  'users' => Icons.people_outline_rounded,
  'organization' => Icons.corporate_fare_outlined,
  'finance' => Icons.account_balance_wallet_outlined,
  'board' => Icons.groups_outlined,
  'events' => Icons.event_outlined,
  'inventory' => Icons.inventory_2_outlined,
  'payments' => Icons.payments_outlined,
  _ => Icons.widgets_outlined,
};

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
            _MessageIcon(icon: icon),
            const SizedBox(height: 18),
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
            tooltip: 'Cerrar sesión',
            onPressed: FirebaseAuth.instance.signOut,
            icon: const Icon(Icons.logout_rounded),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(36),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _MessageIcon(icon: icon),
                  const SizedBox(height: 20),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 10),
                  Text(message, textAlign: TextAlign.center),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MessageIcon extends StatelessWidget {
  const _MessageIcon({required this.icon});
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 78,
      height: 78,
      decoration: const BoxDecoration(
        color: AppTheme.primarySoft,
        shape: BoxShape.circle,
      ),
      child: Icon(icon, size: 36, color: AppTheme.primary),
    );
  }
}
