import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/domain_models.dart';
import 'app_repository.dart';

class FirebaseAuthService implements AuthService {
  FirebaseAuthService({FirebaseAuth? auth})
    : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  @override
  String? get currentUserId => _auth.currentUser?.uid;

  @override
  Stream<String?> get authStateChanges =>
      _auth.authStateChanges().map((user) => user?.uid);

  @override
  Future<String> signIn(String email, String password) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim().toLowerCase(),
        password: password,
      );
      return credential.user!.uid;
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_authMessage(error.code));
    }
  }

  @override
  Future<void> signOut() => _auth.signOut();

  @override
  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim().toLowerCase());
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_authMessage(error.code));
    }
  }

  String _authMessage(String code) => switch (code) {
    'invalid-credential' ||
    'user-not-found' ||
    'wrong-password' => 'Correo o contraseña incorrectos.',
    'user-disabled' => 'Esta cuenta fue deshabilitada.',
    'too-many-requests' =>
      'Demasiados intentos. Espera unos minutos e inténtalo nuevamente.',
    'network-request-failed' => 'No fue posible conectar con Firebase.',
    'email-already-in-use' => 'Este correo ya tiene una cuenta.',
    'weak-password' => 'La contraseña debe tener al menos 6 caracteres.',
    _ => 'No fue posible completar la autenticación ($code).',
  };
}

class FirebaseAppRepository implements AppRepository {
  FirebaseAppRepository({
    FirebaseFirestore? firestore,
    FirebaseFunctions? functions,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _functions =
           functions ??
           FirebaseFunctions.instanceFor(region: 'southamerica-east1');

  final FirebaseFirestore _firestore;
  final FirebaseFunctions _functions;
  final List<ResidentUser> _users = [];
  final List<ResidentialUnit> _units = [];
  final List<StructureNode> _structureNodes = [];
  final List<AuditLogEntry> _auditLogs = [];
  CondominiumConfig _config = defaultCondominiumConfig;

  static const defaultCondominiumConfig = CondominiumConfig(
    id: 'CONJ-001',
    name: 'Conjunto Residencial Junin II',
    nit: '900.000.000-1',
    address: 'Dirección pendiente de actualización',
    city: 'Piedecuesta, Santander',
    propertyKind: PropertyKind.house,
    groupLabel: 'Manzana',
    unitLabel: 'Casa',
  );

  @override
  CondominiumConfig get config => _config;

  @override
  List<ResidentUser> get users => List.unmodifiable(_users);

  @override
  List<ResidentialUnit> get units => List.unmodifiable(_units);

  @override
  List<StructureNode> get structureNodes => List.unmodifiable(_structureNodes);

  @override
  List<AuditLogEntry> get auditLogs => List.unmodifiable(_auditLogs);

  @override
  Future<void> load() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) throw const AuthFailure('No hay una sesión activa.');
    final profileDoc = await _firestore.collection('users').doc(uid).get();
    if (!profileDoc.exists) {
      _users.clear();
      _units.clear();
      return;
    }
    final currentProfile = _userFromMap(profileDoc.id, profileDoc.data()!);
    final canReadDirectory =
        currentProfile.role == UserRole.administrator ||
        currentProfile.role == UserRole.boardMember;
    final configDoc = await _firestore
        .collection('config')
        .doc('condominium')
        .get();

    _config = configDoc.exists
        ? _configFromMap(configDoc.id, configDoc.data()!)
        : defaultCondominiumConfig;
    _users
      ..clear()
      ..addAll(
        canReadDirectory
            ? (await _firestore.collection('users').get()).docs.map(
                (doc) => _userFromMap(doc.id, doc.data()),
              )
            : [currentProfile],
      );
    _units.clear();
    _structureNodes.clear();
    _auditLogs.clear();
    final structureSnapshot = await _firestore
        .collection('structureNodes')
        .get();
    _structureNodes.addAll(
      structureSnapshot.docs.map(
        (doc) => _structureNodeFromMap(doc.id, doc.data()),
      ),
    );
    if (canReadDirectory) {
      final unitsSnapshot = await _firestore.collection('units').get();
      _units.addAll(
        unitsSnapshot.docs.map((doc) => _unitFromMap(doc.id, doc.data())),
      );
      if (currentProfile.role == UserRole.administrator) {
        final auditSnapshot = await _firestore
            .collection('auditLogs')
            .orderBy('createdAt', descending: true)
            .limit(100)
            .get();
        _auditLogs.addAll(
          auditSnapshot.docs.map((doc) => _auditFromMap(doc.id, doc.data())),
        );
      }
    } else if (currentProfile.unitId != null) {
      final unitDoc = await _firestore
          .collection('units')
          .doc(currentProfile.unitId)
          .get();
      if (unitDoc.exists) {
        _units.add(_unitFromMap(unitDoc.id, unitDoc.data()!));
      }
    }
    _users.sort((a, b) => a.fullName.compareTo(b.fullName));
    _units.sort((a, b) => unitDisplayName(a).compareTo(unitDisplayName(b)));
  }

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
      parts.insert(0, '${current.typeLabel} ${current.name}'.trim());
      current = structureNodeById(current.parentId);
    }
    return parts.join(' · ');
  }

  @override
  String unitDisplayName(ResidentialUnit unit) {
    final path = structurePath(unit.structureNodeId);
    return path.isNotEmpty ? path : unit.displayName(_config);
  }

  @override
  bool emailExists(String email, {String? exceptId}) => _users.any(
    (user) =>
        user.id != exceptId &&
        user.email.toLowerCase() == email.trim().toLowerCase(),
  );

  @override
  bool documentExists(String document, {String? exceptId}) => _users.any(
    (user) => user.id != exceptId && user.documentNumber == document.trim(),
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
    final existingUser = userById(user.id);
    final activeAdmins = _users
        .where((item) => item.active && item.role == UserRole.administrator)
        .length;
    if (existingUser?.role == UserRole.administrator &&
        activeAdmins <= 1 &&
        (!user.active || user.role != UserRole.administrator)) {
      throw const AuthFailure(
        'Debe permanecer al menos un administrador activo.',
      );
    }
    try {
      final isCreate = existingUser == null;
      await _functions.httpsCallable('manageUser').call({
        'action': isCreate ? 'create' : 'update',
        if (!isCreate) 'uid': user.id,
        'profile': _userToCallable(user),
        'password': ?initialPassword,
      });
      await load();
    } on FirebaseFunctionsException catch (error) {
      throw AuthFailure(error.message ?? 'No fue posible guardar el usuario.');
    }
  }

  @override
  Future<bool> deleteUser(String id) async {
    final user = userById(id);
    if (user == null) return false;
    if (user.role == UserRole.administrator &&
        _users
                .where(
                  (item) => item.active && item.role == UserRole.administrator,
                )
                .length <=
            1) {
      return false;
    }
    try {
      await _functions.httpsCallable('manageUser').call({
        'action': 'delete',
        'uid': id,
      });
      await load();
      return true;
    } on FirebaseFunctionsException catch (error) {
      throw AuthFailure(error.message ?? 'No fue posible eliminar el usuario.');
    }
  }

  @override
  Future<void> saveUnit(ResidentialUnit unit) async {
    final previous = unitById(unit.id);
    var value = unit;
    if (previous != null && _unitTrace(previous) != _unitTrace(unit)) {
      value = unit.copyWith(
        history: [
          ChangeHistoryEntry(
            changedAt: DateTime.now(),
            changedBy: FirebaseAuth.instance.currentUser?.uid ?? '',
            reason: 'Actualización de propiedad u ocupación',
            summary: _unitTrace(previous),
          ),
          ...previous.history,
        ].take(50).toList(),
      );
    }
    await _firestore.collection('units').doc(value.id).set(_unitToMap(value));
    await _recordAudit(
      action: previous == null ? 'create' : 'update',
      entityType: 'unit',
      entityId: value.id,
      summary: previous == null
          ? 'Propiedad creada: ${unitDisplayName(value)}'
          : 'Propiedad actualizada: ${unitDisplayName(value)}',
    );
    await load();
  }

  @override
  Future<bool> deleteUnit(String id) async {
    if (_users.any((user) => user.unitId == id && user.active)) return false;
    await _firestore.collection('units').doc(id).delete();
    await _recordAudit(
      action: 'delete',
      entityType: 'unit',
      entityId: id,
      summary: 'Propiedad eliminada',
    );
    await load();
    return true;
  }

  @override
  Future<void> saveStructureNode(StructureNode node) async {
    final exists = structureNodeById(node.id) != null;
    await _firestore
        .collection('structureNodes')
        .doc(node.id)
        .set(_structureNodeToMap(node));
    if (node.isProperty && !exists) {
      await _firestore
          .collection('units')
          .doc(node.id)
          .set(
            _unitToMap(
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
            ),
          );
    }
    await _recordAudit(
      action: exists ? 'update' : 'create',
      entityType: 'structureNode',
      entityId: node.id,
      summary: '${node.typeLabel} ${node.name}',
    );
    await load();
  }

  @override
  Future<bool> deleteStructureNode(String id) async {
    if (_structureNodes.any((node) => node.parentId == id)) return false;
    final node = structureNodeById(id);
    if (node == null) return false;
    if (node.isProperty && !await deleteUnit(id)) return false;
    await _firestore.collection('structureNodes').doc(id).delete();
    await _recordAudit(
      action: 'delete',
      entityType: 'structureNode',
      entityId: id,
      summary: '${node.typeLabel} ${node.name}',
    );
    await load();
    return true;
  }

  @override
  Future<void> saveConfig(CondominiumConfig value) async {
    await _firestore
        .collection('config')
        .doc('condominium')
        .set(_configToMap(value));
    await _recordAudit(
      action: 'update',
      entityType: 'config',
      entityId: value.id,
      summary: 'Configuración general actualizada',
    );
    await load();
  }

  @override
  Future<void> recordLogin() async {
    try {
      await _functions.httpsCallable('recordActivity').call({
        'action': 'login',
        'entityType': 'session',
        'entityId': FirebaseAuth.instance.currentUser?.uid ?? '',
        'summary': 'Inicio de sesión',
      });
      await load();
    } on FirebaseFunctionsException {
      // Un fallo de auditoría no debe impedir el acceso del usuario.
    }
  }

  Future<void> _recordAudit({
    required String action,
    required String entityType,
    required String entityId,
    required String summary,
  }) async {
    await _functions.httpsCallable('recordActivity').call({
      'action': action,
      'entityType': entityType,
      'entityId': entityId,
      'summary': summary,
    });
  }

  @override
  String nextId(String prefix) =>
      '$prefix-${DateTime.now().microsecondsSinceEpoch}';
}

Map<String, dynamic> _userToCallable(ResidentUser user) => {
  'firstName': user.firstName,
  'lastName': user.lastName,
  'documentType': user.documentType.name,
  'documentNumber': user.documentNumber,
  'birthDate': user.birthDate.toIso8601String(),
  'email': user.email,
  'phone': user.phone,
  'emergencyContact': user.emergencyContact,
  'role': user.role.name,
  'residencyStatus': user.residencyStatus.name,
  'unitId': user.unitId,
  'externalAddress': user.externalAddress,
  'agencyName': user.agencyName,
  'agencyPhone': user.agencyPhone,
  'isPrimary': user.isPrimary,
  'active': user.active,
};

Map<String, dynamic> _configToMap(CondominiumConfig config) => {
  'name': config.name,
  'nit': config.nit,
  'address': config.address,
  'city': config.city,
  'propertyKind': config.propertyKind.name,
  'groupLabel': config.groupLabel,
  'unitLabel': config.unitLabel,
  'updatedAt': FieldValue.serverTimestamp(),
};

CondominiumConfig _configFromMap(String id, Map<String, dynamic> map) =>
    CondominiumConfig(
      id: id,
      name: map['name'] as String? ?? '',
      nit: map['nit'] as String? ?? '',
      address: map['address'] as String? ?? '',
      city: map['city'] as String? ?? '',
      propertyKind: _enumValue(
        PropertyKind.values,
        map['propertyKind'],
        PropertyKind.house,
      ),
      groupLabel: map['groupLabel'] as String? ?? 'Manzana',
      unitLabel: map['unitLabel'] as String? ?? 'Casa',
    );

ResidentUser _userFromMap(String id, Map<String, dynamic> map) => ResidentUser(
  id: id,
  firstName: map['firstName'] as String? ?? '',
  lastName: map['lastName'] as String? ?? '',
  documentType: _enumValue(
    DocumentType.values,
    map['documentType'],
    DocumentType.citizenshipId,
  ),
  documentNumber: map['documentNumber'] as String? ?? '',
  birthDate: _dateValue(map['birthDate']),
  email: map['email'] as String? ?? '',
  phone: map['phone'] as String? ?? '',
  emergencyContact: map['emergencyContact'] as String? ?? '',
  role: _enumValue(UserRole.values, map['role'], UserRole.resident),
  residencyStatus: _enumValue(
    ResidencyStatus.values,
    map['residencyStatus'],
    ResidencyStatus.tenant,
  ),
  unitId: map['unitId'] as String?,
  externalAddress: map['externalAddress'] as String? ?? '',
  agencyName: map['agencyName'] as String? ?? '',
  agencyPhone: map['agencyPhone'] as String? ?? '',
  isPrimary: map['isPrimary'] as bool? ?? false,
  history: _historyFromList(map['history']),
  active: map['active'] as bool? ?? true,
);

Map<String, dynamic> _unitToMap(ResidentialUnit unit) => {
  'group': unit.group,
  'number': unit.number,
  'occupancyType': unit.occupancyType.name,
  'ownerName': unit.ownerName,
  'ownerDocument': unit.ownerDocument,
  'ownerPhone': unit.ownerPhone,
  'ownerEmail': unit.ownerEmail,
  'agencyName': unit.agencyName,
  'agencyPhone': unit.agencyPhone,
  'active': unit.active,
  'authorizedPeople': unit.authorizedPeople.map(_personToMap).toList(),
  'structureNodeId': unit.structureNodeId,
  'history': unit.history.map(_historyToMap).toList(),
  'updatedAt': FieldValue.serverTimestamp(),
};

ResidentialUnit _unitFromMap(String id, Map<String, dynamic> map) =>
    ResidentialUnit(
      id: id,
      group: map['group'] as String? ?? '',
      number: map['number'] as String? ?? '',
      occupancyType: _enumValue(
        OccupancyType.values,
        map['occupancyType'],
        OccupancyType.vacant,
      ),
      ownerName: map['ownerName'] as String? ?? '',
      ownerDocument: map['ownerDocument'] as String? ?? '',
      ownerPhone: map['ownerPhone'] as String? ?? '',
      ownerEmail: map['ownerEmail'] as String? ?? '',
      agencyName: map['agencyName'] as String? ?? '',
      agencyPhone: map['agencyPhone'] as String? ?? '',
      authorizedPeople: ((map['authorizedPeople'] as List<dynamic>?) ?? [])
          .map(
            (value) => _personFromMap(Map<String, dynamic>.from(value as Map)),
          )
          .toList(),
      structureNodeId: map['structureNodeId'] as String? ?? '',
      history: _historyFromList(map['history']),
      active: map['active'] as bool? ?? true,
    );

Map<String, dynamic> _structureNodeToMap(StructureNode node) => {
  'name': node.name,
  'typeLabel': node.typeLabel,
  'parentId': node.parentId,
  'isProperty': node.isProperty,
  'active': node.active,
  'sortOrder': node.sortOrder,
  'updatedAt': FieldValue.serverTimestamp(),
};

StructureNode _structureNodeFromMap(String id, Map<String, dynamic> map) =>
    StructureNode(
      id: id,
      name: map['name'] as String? ?? '',
      typeLabel: map['typeLabel'] as String? ?? 'Nivel',
      parentId: map['parentId'] as String?,
      isProperty: map['isProperty'] as bool? ?? false,
      active: map['active'] as bool? ?? true,
      sortOrder: (map['sortOrder'] as num?)?.toInt() ?? 0,
    );

Map<String, dynamic> _historyToMap(ChangeHistoryEntry entry) => {
  'changedAt': Timestamp.fromDate(entry.changedAt),
  'changedBy': entry.changedBy,
  'reason': entry.reason,
  'summary': entry.summary,
};

List<ChangeHistoryEntry> _historyFromList(Object? raw) =>
    ((raw as List<dynamic>?) ?? const []).whereType<Map>().map((value) {
      final map = Map<String, dynamic>.from(value);
      return ChangeHistoryEntry(
        changedAt: _dateValue(map['changedAt']),
        changedBy: map['changedBy'] as String? ?? '',
        reason: map['reason'] as String? ?? '',
        summary: map['summary'] as String? ?? '',
      );
    }).toList();

AuditLogEntry _auditFromMap(String id, Map<String, dynamic> map) =>
    AuditLogEntry(
      id: id,
      createdAt: _dateValue(map['createdAt']),
      actorId: map['actorId'] as String? ?? '',
      actorName: map['actorName'] as String? ?? '',
      action: map['action'] as String? ?? '',
      entityType: map['entityType'] as String? ?? '',
      entityId: map['entityId'] as String? ?? '',
      summary: map['summary'] as String? ?? '',
    );

String _unitTrace(ResidentialUnit unit) =>
    'Ocupación: ${unit.occupancyType.label}; propietario: ${unit.ownerName}; '
    'documento: ${unit.ownerDocument}; teléfono: ${unit.ownerPhone}; '
    'correo: ${unit.ownerEmail}; inmobiliaria: ${unit.agencyName}; '
    'teléfono inmobiliaria: ${unit.agencyPhone}';

Map<String, dynamic> _personToMap(AuthorizedPerson person) => {
  'id': person.id,
  'name': person.name,
  'documentType': person.documentType.name,
  'documentNumber': person.documentNumber,
  'birthDate': Timestamp.fromDate(person.birthDate),
  'relationship': person.relationship,
  'phone': person.phone,
  'entryAuthorized': person.entryAuthorized,
};

AuthorizedPerson _personFromMap(Map<String, dynamic> map) => AuthorizedPerson(
  id: map['id'] as String? ?? '',
  name: map['name'] as String? ?? '',
  documentType: _enumValue(
    DocumentType.values,
    map['documentType'],
    DocumentType.citizenshipId,
  ),
  documentNumber: map['documentNumber'] as String? ?? '',
  birthDate: _dateValue(map['birthDate']),
  relationship: map['relationship'] as String? ?? '',
  phone: map['phone'] as String? ?? '',
  entryAuthorized: map['entryAuthorized'] as bool? ?? false,
);

T _enumValue<T extends Enum>(List<T> values, Object? raw, T fallback) {
  for (final value in values) {
    if (value.name == raw) return value;
  }
  return fallback;
}

DateTime _dateValue(Object? value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value) ?? DateTime(1970);
  return DateTime(1970);
}
