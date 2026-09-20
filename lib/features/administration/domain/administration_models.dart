import 'package:cloud_firestore/cloud_firestore.dart';

enum SystemRole { resident, owner, communityAdmin, systemAdmin }

extension SystemRoleX on SystemRole {
  String get value => switch (this) {
    SystemRole.resident => 'resident',
    SystemRole.owner => 'owner',
    SystemRole.communityAdmin => 'community_admin',
    SystemRole.systemAdmin => 'system_admin',
  };
}

class Membership {
  const Membership({
    required this.communityId,
    required this.communityName,
    required this.roles,
    required this.propertyNodeIds,
    required this.active,
  });

  final String communityId;
  final String communityName;
  final List<String> roles;
  final List<String> propertyNodeIds;
  final bool active;

  factory Membership.fromDocument(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    return Membership(
      communityId: data['communityId'] as String? ?? doc.id,
      communityName: data['communityName'] as String? ?? 'Conjunto sin nombre',
      roles: List<String>.from(data['roles'] as List? ?? const []),
      propertyNodeIds: List<String>.from(
        data['propertyNodeIds'] as List? ?? const [],
      ),
      active: data['active'] as bool? ?? true,
    );
  }

  bool hasAnyRole(Iterable<String> allowed) =>
      roles.any((role) => allowed.contains(role));
}

class Community {
  const Community({
    required this.id,
    required this.name,
    required this.address,
    required this.deedNumber,
    required this.propertyNumber,
    required this.taxId,
  });

  final String id;
  final String name;
  final String address;
  final String deedNumber;
  final String propertyNumber;
  final String taxId;

  factory Community.fromDocument(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    return Community(
      id: doc.id,
      name: data['name'] as String? ?? '',
      address: data['address'] as String? ?? '',
      deedNumber: data['deedNumber'] as String? ?? '',
      propertyNumber: data['propertyNumber'] as String? ?? '',
      taxId: data['taxId'] as String? ?? '',
    );
  }
}

class PropertyNode {
  const PropertyNode({
    required this.id,
    required this.name,
    required this.kind,
    required this.code,
    required this.parentId,
    required this.order,
    required this.isCommonArea,
    required this.active,
  });

  final String id;
  final String name;
  final String kind;
  final String code;
  final String? parentId;
  final int order;
  final bool isCommonArea;
  final bool active;

  factory PropertyNode.fromDocument(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? const <String, dynamic>{};
    return PropertyNode(
      id: doc.id,
      name: data['name'] as String? ?? '',
      kind: data['kind'] as String? ?? 'unidad',
      code: data['code'] as String? ?? '',
      parentId: data['parentId'] as String?,
      order: (data['order'] as num?)?.toInt() ?? 0,
      isCommonArea: data['isCommonArea'] as bool? ?? false,
      active: data['active'] as bool? ?? true,
    );
  }
}

class ModuleDefinition {
  const ModuleDefinition(this.key, this.label, this.description);

  final String key;
  final String label;
  final String description;
}

class ModuleRecord {
  const ModuleRecord({
    required this.id,
    required this.data,
    required this.fromCache,
  });

  final String id;
  final Map<String, dynamic> data;
  final bool fromCache;
}

const administrationModules = <ModuleDefinition>[
  ModuleDefinition('property', 'Propiedad', 'Datos y árbol de divisiones'),
  ModuleDefinition('users', 'Usuarios', 'Personas, roles, QR y dispositivos'),
  ModuleDefinition(
    'organization',
    'Organización',
    'Junta, administración y proveedores',
  ),
  ModuleDefinition('finance', 'Finanzas', 'Gastos, ingresos, cobros y cartera'),
  ModuleDefinition(
    'board',
    'Junta directiva',
    'Reuniones, quórum, actas y asistencia',
  ),
  ModuleDefinition(
    'events',
    'Eventos',
    'Convocatorias, formularios y reservas',
  ),
  ModuleDefinition(
    'inventory',
    'Inventario',
    'Bienes, compras, ventas y bajas',
  ),
  ModuleDefinition('payments', 'Pagos', 'Recibos, conceptos y pasarela'),
];

bool canAccessModule(Membership membership, String moduleKey) {
  if (membership.hasAnyRole(const ['community_admin', 'system_admin'])) {
    return true;
  }
  return switch (moduleKey) {
    'property' || 'board' || 'events' || 'payments' => true,
    'organization' ||
    'finance' => membership.hasAnyRole(const ['board_member']),
    'inventory' => membership.hasAnyRole(const ['board_member', 'vigilance']),
    'users' => false,
    _ => false,
  };
}
