import 'dart:async';

import '../models/domain_models.dart';
import 'app_repository.dart';

class DemoRepository implements AppRepository {
  DemoRepository.seeded()
    : config = const CondominiumConfig(
        id: 'CONJ-001',
        name: 'Conjunto Residencial Junin II',
        nit: '900.000.000-1',
        address: 'Dirección de demostración',
        city: 'Piedecuesta, Santander',
        propertyKind: PropertyKind.house,
        groupLabel: 'Manzana',
        unitLabel: 'Casa',
      ),
      _structureNodes = _seedStructureNodes(),
      _units = _seedUnits(),
      _users = _seedUsers();

  @override
  CondominiumConfig config;
  final List<ResidentUser> _users;
  final List<ResidentialUnit> _units;
  final List<StructureNode> _structureNodes;
  final List<AuditLogEntry> _auditLogs = [];

  @override
  List<ResidentUser> get users => List.unmodifiable(_users);
  @override
  List<ResidentialUnit> get units => List.unmodifiable(_units);
  @override
  List<StructureNode> get structureNodes => List.unmodifiable(_structureNodes);
  @override
  List<AuditLogEntry> get auditLogs => List.unmodifiable(_auditLogs);

  @override
  Future<void> load() async {}

  @override
  ResidentUser? userById(String id) {
    for (final user in _users) {
      if (user.id == id) return user;
    }
    return null;
  }

  @override
  ResidentialUnit? unitById(String? id) {
    for (final unit in _units) {
      if (unit.id == id) return unit;
    }
    return null;
  }

  @override
  StructureNode? structureNodeById(String? id) {
    for (final node in _structureNodes) {
      if (node.id == id) return node;
    }
    return null;
  }

  @override
  String structurePath(String? nodeId) {
    final parts = <String>[];
    final visited = <String>{};
    var current = structureNodeById(nodeId);
    while (current != null && visited.add(current.id)) {
      parts.insert(0, '${current.typeLabel} ${current.name}');
      current = structureNodeById(current.parentId);
    }
    return parts.join(' · ');
  }

  @override
  String unitDisplayName(ResidentialUnit unit) {
    final path = structurePath(unit.structureNodeId);
    return path.isEmpty ? unit.displayName(config) : path;
  }

  @override
  bool emailExists(String email, {String? exceptId}) => _users.any(
    (user) =>
        user.id != exceptId &&
        user.email.toLowerCase() == email.trim().toLowerCase(),
  );

  @override
  bool documentExists(String document, {String? exceptId}) => _users.any(
    (user) =>
        user.id != exceptId && user.documentNumber.trim() == document.trim(),
  );

  @override
  bool unitAddressExists(String group, String number, {String? exceptId}) =>
      _units.any(
        (unit) =>
            unit.id != exceptId &&
            unit.group.toLowerCase() == group.trim().toLowerCase() &&
            unit.number.toLowerCase() == number.trim().toLowerCase(),
      );

  @override
  Future<void> saveUser(ResidentUser user, {String? initialPassword}) async {
    if (user.isPrimary && user.unitId != null) {
      for (var i = 0; i < _users.length; i++) {
        final item = _users[i];
        if (item.id != user.id &&
            item.unitId == user.unitId &&
            item.isPrimary) {
          _users[i] = item.copyWith(isPrimary: false);
        }
      }
    }
    final index = _users.indexWhere((item) => item.id == user.id);
    if (index != -1 &&
        _users[index].role == UserRole.administrator &&
        _users
                .where(
                  (item) => item.active && item.role == UserRole.administrator,
                )
                .length <=
            1 &&
        (!user.active || user.role != UserRole.administrator)) {
      throw const AuthFailure(
        'Debe permanecer al menos un administrador activo.',
      );
    }
    if (index == -1) {
      _users.add(user);
    } else {
      _users[index] = user;
    }
  }

  @override
  Future<bool> deleteUser(String id) async {
    final index = _users.indexWhere((user) => user.id == id);
    if (index == -1) return false;
    if (_users[index].role == UserRole.administrator &&
        _users
                .where(
                  (item) => item.active && item.role == UserRole.administrator,
                )
                .length <=
            1) {
      return false;
    }
    _users.removeAt(index);
    return true;
  }

  @override
  Future<void> saveUnit(ResidentialUnit unit) async {
    final index = _units.indexWhere((item) => item.id == unit.id);
    if (index == -1) {
      _units.add(unit);
    } else {
      _units[index] = unit;
    }
  }

  @override
  Future<void> saveStructureNode(StructureNode node) async {
    final index = _structureNodes.indexWhere((item) => item.id == node.id);
    if (index == -1) {
      _structureNodes.add(node);
      if (node.isProperty) {
        _units.add(
          ResidentialUnit(
            id: node.id,
            group: '',
            number: node.name,
            structureNodeId: node.id,
            occupancyType: OccupancyType.vacant,
            ownerName: 'Pendiente por registrar',
            ownerDocument: 'Pendiente',
            ownerPhone: 'Pendiente',
            ownerEmail: 'pendiente@juninii.demo',
            agencyName: '',
            agencyPhone: '',
            authorizedPeople: const [],
          ),
        );
      }
    } else {
      _structureNodes[index] = node;
    }
  }

  @override
  Future<bool> deleteStructureNode(String id) async {
    if (_structureNodes.any((node) => node.parentId == id)) return false;
    final node = structureNodeById(id);
    if (node == null) return false;
    if (node.isProperty && !await deleteUnit(id)) return false;
    _structureNodes.removeWhere((item) => item.id == id);
    return true;
  }

  @override
  Future<bool> deleteUnit(String id) async {
    if (_users.any((user) => user.unitId == id)) return false;
    _units.removeWhere((unit) => unit.id == id);
    return true;
  }

  @override
  Future<void> saveConfig(CondominiumConfig value) async => config = value;

  @override
  Future<void> recordLogin() async {}

  @override
  String nextId(String prefix) =>
      '$prefix-${DateTime.now().microsecondsSinceEpoch}';

  static List<StructureNode> _seedStructureNodes() => const [
    StructureNode(id: 'ROOT-JUNIN', name: 'Junin II', typeLabel: 'Conjunto'),
    StructureNode(
      id: 'BLOCK-A',
      name: 'A',
      typeLabel: 'Manzana',
      parentId: 'ROOT-JUNIN',
    ),
    StructureNode(
      id: 'BLOCK-B',
      name: 'B',
      typeLabel: 'Manzana',
      parentId: 'ROOT-JUNIN',
    ),
    StructureNode(
      id: 'BLOCK-C',
      name: 'C',
      typeLabel: 'Manzana',
      parentId: 'ROOT-JUNIN',
    ),
    StructureNode(
      id: 'UNIT-A-01',
      name: '01',
      typeLabel: 'Casa',
      parentId: 'BLOCK-A',
      isProperty: true,
    ),
    StructureNode(
      id: 'UNIT-B-12',
      name: '12',
      typeLabel: 'Casa',
      parentId: 'BLOCK-B',
      isProperty: true,
    ),
    StructureNode(
      id: 'UNIT-C-07',
      name: '07',
      typeLabel: 'Casa',
      parentId: 'BLOCK-C',
      isProperty: true,
    ),
  ];

  static List<ResidentialUnit> _seedUnits() => [
    ResidentialUnit(
      id: 'UNIT-A-01',
      structureNodeId: 'UNIT-A-01',
      group: 'A',
      number: '01',
      occupancyType: OccupancyType.ownerOccupied,
      ownerName: 'Familia Administradora Demo',
      ownerDocument: '1.000.000.001',
      ownerPhone: '300 000 0001',
      ownerEmail: 'propietario.a01@demo.com',
      agencyName: '',
      agencyPhone: '',
      authorizedPeople: [
        AuthorizedPerson(
          id: 'AUTH-A01-1',
          name: 'Familiar Autorizado A01',
          documentType: DocumentType.citizenshipId,
          documentNumber: '1.100.000.001',
          birthDate: DateTime(1995, 4, 12),
          relationship: 'Familiar',
          phone: '310 000 0001',
          entryAuthorized: true,
        ),
      ],
    ),
    ResidentialUnit(
      id: 'UNIT-B-12',
      structureNodeId: 'UNIT-B-12',
      group: 'B',
      number: '12',
      occupancyType: OccupancyType.rented,
      ownerName: 'Propietario Genérico B12',
      ownerDocument: '1.000.000.012',
      ownerPhone: '300 000 0012',
      ownerEmail: 'propietario.b12@demo.com',
      agencyName: 'Inmobiliaria Demo Santander',
      agencyPhone: '607 600 0012',
      authorizedPeople: [
        AuthorizedPerson(
          id: 'AUTH-B12-1',
          name: 'Residente Secundario B12',
          documentType: DocumentType.citizenshipId,
          documentNumber: '1.100.000.012',
          birthDate: DateTime(1990, 8, 20),
          relationship: 'Cónyuge',
          phone: '310 000 0012',
          entryAuthorized: true,
        ),
      ],
    ),
    const ResidentialUnit(
      id: 'UNIT-C-07',
      structureNodeId: 'UNIT-C-07',
      group: 'C',
      number: '07',
      occupancyType: OccupancyType.vacant,
      ownerName: 'Propietario Genérico C07',
      ownerDocument: '1.000.000.007',
      ownerPhone: '300 000 0007',
      ownerEmail: 'propietario.c07@demo.com',
      agencyName: '',
      agencyPhone: '',
      authorizedPeople: [],
    ),
  ];

  static List<ResidentUser> _seedUsers() => [
    ResidentUser(
      id: 'USR-ADMIN',
      firstName: 'Administrador',
      lastName: 'Demo',
      documentType: DocumentType.citizenshipId,
      documentNumber: '1.000.100.001',
      birthDate: DateTime(1985, 1, 15),
      email: 'admin@juninii.demo',
      phone: '300 100 0001',
      emergencyContact: '300 900 0001',
      role: UserRole.administrator,
      residencyStatus: ResidencyStatus.nonResidentOwner,
      unitId: null,
      externalAddress: 'Calle 45 # 20-18, Bucaramanga',
    ),
    ResidentUser(
      id: 'USR-JUNTA-1',
      firstName: 'Miembro Junta',
      lastName: 'Uno',
      documentType: DocumentType.citizenshipId,
      documentNumber: '1.000.200.001',
      birthDate: DateTime(1979, 5, 8),
      email: 'junta1@juninii.demo',
      phone: '301 200 0001',
      emergencyContact: '301 900 0001',
      role: UserRole.boardMember,
      residencyStatus: ResidencyStatus.residentOwner,
      unitId: 'UNIT-A-01',
      externalAddress: '',
    ),
    ResidentUser(
      id: 'USR-JUNTA-2',
      firstName: 'Miembro Junta',
      lastName: 'Dos',
      documentType: DocumentType.citizenshipId,
      documentNumber: '1.000.200.002',
      birthDate: DateTime(1988, 11, 23),
      email: 'junta2@juninii.demo',
      phone: '301 200 0002',
      emergencyContact: '301 900 0002',
      role: UserRole.boardMember,
      residencyStatus: ResidencyStatus.nonResidentOwner,
      unitId: 'UNIT-C-07',
      externalAddress: '',
      isPrimary: true,
    ),
    ResidentUser(
      id: 'USR-RES-1',
      firstName: 'Residente Casa',
      lastName: 'Uno',
      documentType: DocumentType.citizenshipId,
      documentNumber: '1.000.300.001',
      birthDate: DateTime(1992, 3, 18),
      email: 'residente1@juninii.demo',
      phone: '302 300 0001',
      emergencyContact: '302 900 0001',
      role: UserRole.resident,
      residencyStatus: ResidencyStatus.residentOwner,
      unitId: 'UNIT-A-01',
      externalAddress: '',
      isPrimary: true,
    ),
    ResidentUser(
      id: 'USR-RES-2',
      firstName: 'Residente Casa',
      lastName: 'Dos',
      documentType: DocumentType.citizenshipId,
      documentNumber: '1.000.300.002',
      birthDate: DateTime(1998, 7, 4),
      email: 'residente2@juninii.demo',
      phone: '302 300 0002',
      emergencyContact: '302 900 0002',
      role: UserRole.resident,
      residencyStatus: ResidencyStatus.tenant,
      unitId: 'UNIT-B-12',
      externalAddress: '',
      agencyName: 'Inmobiliaria Demo Santander',
      agencyPhone: '607 600 0012',
      isPrimary: true,
    ),
  ];
}

class DemoAuthService implements AuthService {
  DemoAuthService(this.repository);

  final DemoRepository repository;
  String? _currentUserId;
  final StreamController<String?> _controller = StreamController.broadcast();

  static const credentials = {
    'admin@juninii.demo': 'Admin123*',
    'junta1@juninii.demo': 'Junta123*',
    'junta2@juninii.demo': 'Junta123*',
    'residente1@juninii.demo': 'Residente123*',
    'residente2@juninii.demo': 'Residente123*',
  };

  @override
  String? get currentUserId => _currentUserId;

  @override
  Stream<String?> get authStateChanges => _controller.stream;

  @override
  Future<String> signIn(String email, String password) async {
    final normalized = email.trim().toLowerCase();
    if (credentials[normalized] != password) {
      throw const AuthFailure('Correo o contraseña incorrectos.');
    }
    final user = repository.users.firstWhere(
      (item) => item.email.toLowerCase() == normalized,
    );
    if (!user.active) throw const AuthFailure('Esta cuenta está inactiva.');
    _currentUserId = user.id;
    _controller.add(user.id);
    return user.id;
  }

  @override
  Future<void> signOut() async {
    _currentUserId = null;
    _controller.add(null);
  }

  @override
  Future<void> sendPasswordReset(String email) async {}
}
