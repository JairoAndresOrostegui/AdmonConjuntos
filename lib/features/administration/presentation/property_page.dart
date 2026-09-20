import 'package:flutter/material.dart';

import '../../../app/theme/app_theme.dart';
import '../data/administration_repository.dart';
import '../domain/administration_models.dart';
import 'module_page.dart';

class PropertyPage extends StatelessWidget {
  const PropertyPage({
    required this.membership,
    required this.repository,
    super.key,
  });

  final Membership membership;
  final AdministrationRepository repository;

  bool get _canEdit =>
      membership.hasAnyRole(const ['community_admin', 'system_admin']);

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Community?>(
      stream: repository.watchCommunity(membership.communityId),
      builder: (context, communitySnapshot) {
        return StreamBuilder<List<PropertyNode>>(
          stream: repository.watchPropertyNodes(membership.communityId),
          builder: (context, nodeSnapshot) {
            if (communitySnapshot.hasError || nodeSnapshot.hasError) {
              return Center(
                child: Text(
                  friendlyFirebaseError(
                    (communitySnapshot.error ?? nodeSnapshot.error)!,
                  ),
                  textAlign: TextAlign.center,
                ),
              );
            }
            if (!communitySnapshot.hasData || !nodeSnapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final community = communitySnapshot.data;
            if (community == null) {
              return const Center(child: Text('El conjunto ya no existe.'));
            }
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
                      child: const Icon(
                        Icons.account_tree_outlined,
                        color: AppTheme.primary,
                      ),
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Propiedad',
                            style: Theme.of(context).textTheme.headlineMedium,
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Información legal y estructura física del conjunto.',
                          ),
                        ],
                      ),
                    ),
                    if (_canEdit)
                      FilledButton.icon(
                        onPressed: () => _editCommunity(context, community),
                        icon: const Icon(Icons.edit_outlined),
                        label: const Text('Editar datos'),
                      ),
                  ],
                ),
                const SizedBox(height: 22),
                _CommunityDetails(community: community),
                const SizedBox(height: 30),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'División de la propiedad',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    if (_canEdit)
                      OutlinedButton.icon(
                        onPressed: () => _addNode(
                          context,
                          parent: null,
                          siblingCount: nodeSnapshot.data!
                              .where((node) => node.parentId == null)
                              .length,
                        ),
                        icon: const Icon(Icons.add),
                        label: const Text('Agregar nivel raíz'),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                if (nodeSnapshot.data!.isEmpty)
                  const _EmptyTree()
                else
                  _PropertyTree(
                    nodes: nodeSnapshot.data!,
                    canEdit: _canEdit,
                    onAddChild: (parent, count) =>
                        _addNode(context, parent: parent, siblingCount: count),
                    onArchive: (node) => _archive(context, node),
                  ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _editCommunity(BuildContext context, Community community) async {
    final result = await showDialog<_CommunityInput>(
      context: context,
      builder: (_) => _CommunityDialog(community: community),
    );
    if (result == null) return;
    try {
      await repository.updateCommunity(
        membership.communityId,
        name: result.name,
        address: result.address,
        deedNumber: result.deedNumber,
        propertyNumber: result.propertyNumber,
        taxId: result.taxId,
      );
    } catch (error) {
      if (context.mounted) _showError(context, error);
    }
  }

  Future<void> _addNode(
    BuildContext context, {
    required PropertyNode? parent,
    required int siblingCount,
  }) async {
    final result = await showDialog<_NodeInput>(
      context: context,
      builder: (_) => _NodeDialog(parent: parent),
    );
    if (result == null) return;
    try {
      await repository.createPropertyNode(
        membership.communityId,
        name: result.name,
        kind: result.kind,
        code: result.code,
        parentId: parent?.id,
        isCommonArea: result.isCommonArea,
        order: siblingCount,
      );
    } catch (error) {
      if (context.mounted) _showError(context, error);
    }
  }

  Future<void> _archive(BuildContext context, PropertyNode node) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Archivar división'),
        content: Text(
          '“${node.name}” dejará de estar disponible para nuevas asignaciones. '
          'El registro histórico no se eliminará.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Archivar'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await repository.archivePropertyNode(membership.communityId, node);
    } catch (error) {
      if (context.mounted) _showError(context, error);
    }
  }

  void _showError(BuildContext context, Object error) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('No fue posible guardar: $error')));
  }
}

class _CommunityDetails extends StatelessWidget {
  const _CommunityDetails({required this.community});

  final Community community;

  @override
  Widget build(BuildContext context) {
    final values = {
      'Nombre': community.name,
      'Dirección': community.address,
      'Escritura': community.deedNumber,
      'Número de predio': community.propertyNumber,
      'NIT': community.taxId,
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Wrap(
          spacing: 36,
          runSpacing: 22,
          children: values.entries
              .map(
                (entry) => SizedBox(
                  width: 230,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.key,
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        entry.value.isEmpty ? 'Sin registrar' : entry.value,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              )
              .toList(),
        ),
      ),
    );
  }
}

class _PropertyTree extends StatelessWidget {
  const _PropertyTree({
    required this.nodes,
    required this.canEdit,
    required this.onAddChild,
    required this.onArchive,
  });

  final List<PropertyNode> nodes;
  final bool canEdit;
  final void Function(PropertyNode node, int childCount) onAddChild;
  final ValueChanged<PropertyNode> onArchive;

  @override
  Widget build(BuildContext context) {
    final children = <String?, List<PropertyNode>>{};
    for (final node in nodes) {
      children.putIfAbsent(node.parentId, () => []).add(node);
    }
    final roots = children[null] ?? const <PropertyNode>[];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: roots.isEmpty
            ? const Text(
                'Hay divisiones sin un padre válido. Revisa la integridad de los datos.',
              )
            : Column(
                children: roots
                    .map(
                      (node) => _TreeNode(
                        node: node,
                        childrenByParent: children,
                        canEdit: canEdit,
                        onAddChild: onAddChild,
                        onArchive: onArchive,
                        visited: const {},
                      ),
                    )
                    .toList(),
              ),
      ),
    );
  }
}

class _TreeNode extends StatelessWidget {
  const _TreeNode({
    required this.node,
    required this.childrenByParent,
    required this.canEdit,
    required this.onAddChild,
    required this.onArchive,
    required this.visited,
  });

  final PropertyNode node;
  final Map<String?, List<PropertyNode>> childrenByParent;
  final bool canEdit;
  final void Function(PropertyNode node, int childCount) onAddChild;
  final ValueChanged<PropertyNode> onArchive;
  final Set<String> visited;

  @override
  Widget build(BuildContext context) {
    if (visited.contains(node.id)) {
      return ListTile(
        leading: const Icon(Icons.error_outline),
        title: Text('Ciclo detectado en ${node.name}'),
      );
    }
    final nextVisited = {...visited, node.id};
    final children = childrenByParent[node.id] ?? const <PropertyNode>[];
    final title = Row(
      children: [
        Expanded(child: Text(node.name)),
        if (!node.active)
          const Chip(
            label: Text('Archivado'),
            visualDensity: VisualDensity.compact,
          ),
      ],
    );
    return ExpansionTile(
      key: PageStorageKey(node.id),
      initiallyExpanded: node.parentId == null,
      leading: Icon(
        node.isCommonArea
            ? Icons.park_outlined
            : children.isEmpty
            ? Icons.home_outlined
            : Icons.apartment_outlined,
      ),
      iconColor: AppTheme.primary,
      collapsedIconColor: AppTheme.textMuted,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      collapsedShape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      title: title,
      subtitle: Text(
        '${node.kind}${node.code.isEmpty ? '' : ' · ${node.code}'}',
      ),
      trailing: canEdit && node.active
          ? PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'add') onAddChild(node, children.length);
                if (value == 'archive') onArchive(node);
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'add', child: Text('Agregar subdivisión')),
                PopupMenuItem(value: 'archive', child: Text('Archivar')),
              ],
            )
          : null,
      childrenPadding: const EdgeInsets.only(left: 24),
      children: children
          .map(
            (child) => _TreeNode(
              node: child,
              childrenByParent: childrenByParent,
              canEdit: canEdit,
              onAddChild: onAddChild,
              onArchive: onArchive,
              visited: nextVisited,
            ),
          )
          .toList(),
    );
  }
}

class _EmptyTree extends StatelessWidget {
  const _EmptyTree();

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(28),
        child: Row(
          children: [
            Icon(Icons.account_tree_outlined, size: 42),
            SizedBox(width: 16),
            Expanded(
              child: Text(
                'Aún no hay divisiones. Puedes comenzar por una torre, bloque, '
                'manzana, zona común o cualquier nivel que use el conjunto.',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CommunityInput {
  const _CommunityInput(
    this.name,
    this.address,
    this.deedNumber,
    this.propertyNumber,
    this.taxId,
  );
  final String name;
  final String address;
  final String deedNumber;
  final String propertyNumber;
  final String taxId;
}

class _CommunityDialog extends StatefulWidget {
  const _CommunityDialog({required this.community});
  final Community community;

  @override
  State<_CommunityDialog> createState() => _CommunityDialogState();
}

class _CommunityDialogState extends State<_CommunityDialog> {
  final _key = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.community.name);
  late final _address = TextEditingController(text: widget.community.address);
  late final _deed = TextEditingController(text: widget.community.deedNumber);
  late final _property = TextEditingController(
    text: widget.community.propertyNumber,
  );
  late final _taxId = TextEditingController(text: widget.community.taxId);

  @override
  void dispose() {
    for (final controller in [_name, _address, _deed, _property, _taxId]) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Datos del conjunto'),
      content: SizedBox(
        width: 520,
        child: Form(
          key: _key,
          child: SingleChildScrollView(
            child: Column(
              children: [
                _field(_name, 'Nombre', required: true),
                _field(_address, 'Dirección'),
                _field(_deed, 'Número de escritura'),
                _field(_property, 'Número de predio'),
                _field(_taxId, 'NIT'),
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
        FilledButton(onPressed: _submit, child: const Text('Guardar')),
      ],
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    bool required = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        decoration: InputDecoration(labelText: label),
        validator: required
            ? (value) => value == null || value.trim().isEmpty
                  ? 'Este campo es obligatorio'
                  : null
            : null,
      ),
    );
  }

  void _submit() {
    if (!_key.currentState!.validate()) return;
    Navigator.pop(
      context,
      _CommunityInput(
        _name.text,
        _address.text,
        _deed.text,
        _property.text,
        _taxId.text,
      ),
    );
  }
}

class _NodeInput {
  const _NodeInput(this.name, this.kind, this.code, this.isCommonArea);
  final String name;
  final String kind;
  final String code;
  final bool isCommonArea;
}

class _NodeDialog extends StatefulWidget {
  const _NodeDialog({required this.parent});
  final PropertyNode? parent;

  @override
  State<_NodeDialog> createState() => _NodeDialogState();
}

class _NodeDialogState extends State<_NodeDialog> {
  final _key = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _kind = TextEditingController();
  final _code = TextEditingController();
  bool _common = false;

  @override
  void dispose() {
    _name.dispose();
    _kind.dispose();
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.parent == null
            ? 'Nueva división raíz'
            : 'Subdivisión de ${widget.parent!.name}',
      ),
      content: SizedBox(
        width: 480,
        child: Form(
          key: _key,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _name,
                decoration: const InputDecoration(
                  labelText: 'Nombre',
                  hintText: 'Torre 1',
                ),
                validator: _required,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _kind,
                decoration: const InputDecoration(
                  labelText: 'Tipo',
                  hintText: 'torre, bloque, piso, apartamento…',
                ),
                validator: _required,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _code,
                decoration: const InputDecoration(
                  labelText: 'Código interno (opcional)',
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Es zona o bien común'),
                value: _common,
                onChanged: (value) => setState(() => _common = value),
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
        FilledButton(onPressed: _submit, child: const Text('Crear')),
      ],
    );
  }

  String? _required(String? value) => value == null || value.trim().isEmpty
      ? 'Este campo es obligatorio'
      : null;

  void _submit() {
    if (!_key.currentState!.validate()) return;
    Navigator.pop(
      context,
      _NodeInput(_name.text, _kind.text, _code.text, _common),
    );
  }
}
