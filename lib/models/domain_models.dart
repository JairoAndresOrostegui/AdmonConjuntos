enum UserRole { administrator, boardMember, resident }

extension UserRoleInfo on UserRole {
  String get label => switch (this) {
    UserRole.administrator => 'Administrador',
    UserRole.boardMember => 'Miembro de junta',
    UserRole.resident => 'Residente',
  };
}

enum ResidencyStatus {
  residentOwner,
  nonResidentOwner,
  tenant,
  authorizedFamily,
}

extension ResidencyStatusInfo on ResidencyStatus {
  String get label => switch (this) {
    ResidencyStatus.residentOwner => 'Propietario residente',
    ResidencyStatus.nonResidentOwner => 'Propietario no residente',
    ResidencyStatus.tenant => 'Arrendatario residente',
    ResidencyStatus.authorizedFamily => 'Familiar residente',
  };
}

enum DocumentType { citizenshipId, foreignerId, passport }

extension DocumentTypeInfo on DocumentType {
  String get label => switch (this) {
    DocumentType.citizenshipId => 'Cédula de ciudadanía',
    DocumentType.foreignerId => 'Cédula de extranjería',
    DocumentType.passport => 'Pasaporte',
  };
}

enum PropertyKind { house, apartment }

extension PropertyKindInfo on PropertyKind {
  String get label => switch (this) {
    PropertyKind.house => 'Casas',
    PropertyKind.apartment => 'Apartamentos',
  };
}

enum OccupancyType { ownerOccupied, familyOccupied, rented, vacant }

extension OccupancyTypeInfo on OccupancyType {
  String get label => switch (this) {
    OccupancyType.ownerOccupied => 'Habita el propietario',
    OccupancyType.familyOccupied => 'Habita un familiar',
    OccupancyType.rented => 'Arrendada',
    OccupancyType.vacant => 'Desocupada',
  };
}

class StructureNode {
  const StructureNode({
    required this.id,
    required this.name,
    required this.typeLabel,
    this.parentId,
    this.isProperty = false,
    this.active = true,
    this.sortOrder = 0,
  });

  final String id;
  final String name;
  final String typeLabel;
  final String? parentId;
  final bool isProperty;
  final bool active;
  final int sortOrder;

  StructureNode copyWith({
    String? name,
    String? typeLabel,
    String? parentId,
    bool clearParent = false,
    bool? isProperty,
    bool? active,
    int? sortOrder,
  }) => StructureNode(
    id: id,
    name: name ?? this.name,
    typeLabel: typeLabel ?? this.typeLabel,
    parentId: clearParent ? null : (parentId ?? this.parentId),
    isProperty: isProperty ?? this.isProperty,
    active: active ?? this.active,
    sortOrder: sortOrder ?? this.sortOrder,
  );
}

class ChangeHistoryEntry {
  const ChangeHistoryEntry({
    required this.changedAt,
    required this.changedBy,
    required this.reason,
    required this.summary,
  });

  final DateTime changedAt;
  final String changedBy;
  final String reason;
  final String summary;
}

class AuditLogEntry {
  const AuditLogEntry({
    required this.id,
    required this.createdAt,
    required this.actorId,
    required this.actorName,
    required this.action,
    required this.entityType,
    required this.entityId,
    required this.summary,
  });

  final String id;
  final DateTime createdAt;
  final String actorId;
  final String actorName;
  final String action;
  final String entityType;
  final String entityId;
  final String summary;
}

class CondominiumConfig {
  const CondominiumConfig({
    required this.id,
    required this.name,
    required this.nit,
    required this.address,
    required this.city,
    required this.propertyKind,
    required this.groupLabel,
    required this.unitLabel,
  });

  final String id;
  final String name;
  final String nit;
  final String address;
  final String city;
  final PropertyKind propertyKind;
  final String groupLabel;
  final String unitLabel;

  CondominiumConfig copyWith({
    String? name,
    String? nit,
    String? address,
    String? city,
    PropertyKind? propertyKind,
    String? groupLabel,
    String? unitLabel,
  }) {
    return CondominiumConfig(
      id: id,
      name: name ?? this.name,
      nit: nit ?? this.nit,
      address: address ?? this.address,
      city: city ?? this.city,
      propertyKind: propertyKind ?? this.propertyKind,
      groupLabel: groupLabel ?? this.groupLabel,
      unitLabel: unitLabel ?? this.unitLabel,
    );
  }
}

class ResidentUser {
  const ResidentUser({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.documentType,
    required this.documentNumber,
    required this.birthDate,
    required this.email,
    required this.phone,
    required this.emergencyContact,
    required this.role,
    required this.residencyStatus,
    required this.unitId,
    required this.externalAddress,
    this.agencyName = '',
    this.agencyPhone = '',
    this.isPrimary = false,
    this.history = const [],
    this.active = true,
  });

  final String id;
  final String firstName;
  final String lastName;
  final DocumentType documentType;
  final String documentNumber;
  final DateTime birthDate;
  final String email;
  final String phone;
  final String emergencyContact;
  final UserRole role;
  final ResidencyStatus residencyStatus;
  final String? unitId;
  final String externalAddress;
  final String agencyName;
  final String agencyPhone;
  final bool isPrimary;
  final List<ChangeHistoryEntry> history;
  final bool active;

  String get fullName => '$firstName $lastName';

  int get age {
    final today = DateTime.now();
    var result = today.year - birthDate.year;
    if (today.month < birthDate.month ||
        (today.month == birthDate.month && today.day < birthDate.day)) {
      result--;
    }
    return result;
  }

  ResidentUser copyWith({
    String? firstName,
    String? lastName,
    DocumentType? documentType,
    String? documentNumber,
    DateTime? birthDate,
    String? email,
    String? phone,
    String? emergencyContact,
    UserRole? role,
    ResidencyStatus? residencyStatus,
    String? unitId,
    bool clearUnit = false,
    String? externalAddress,
    String? agencyName,
    String? agencyPhone,
    bool? isPrimary,
    List<ChangeHistoryEntry>? history,
    bool? active,
  }) {
    return ResidentUser(
      id: id,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      documentType: documentType ?? this.documentType,
      documentNumber: documentNumber ?? this.documentNumber,
      birthDate: birthDate ?? this.birthDate,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      emergencyContact: emergencyContact ?? this.emergencyContact,
      role: role ?? this.role,
      residencyStatus: residencyStatus ?? this.residencyStatus,
      unitId: clearUnit ? null : (unitId ?? this.unitId),
      externalAddress: externalAddress ?? this.externalAddress,
      agencyName: agencyName ?? this.agencyName,
      agencyPhone: agencyPhone ?? this.agencyPhone,
      isPrimary: isPrimary ?? this.isPrimary,
      history: history ?? this.history,
      active: active ?? this.active,
    );
  }
}

class AuthorizedPerson {
  const AuthorizedPerson({
    required this.id,
    required this.name,
    required this.documentType,
    required this.documentNumber,
    required this.birthDate,
    required this.relationship,
    required this.phone,
    required this.entryAuthorized,
  });

  final String id;
  final String name;
  final DocumentType documentType;
  final String documentNumber;
  final DateTime birthDate;
  final String relationship;
  final String phone;
  final bool entryAuthorized;

  int get age {
    final today = DateTime.now();
    var result = today.year - birthDate.year;
    if (today.month < birthDate.month ||
        (today.month == birthDate.month && today.day < birthDate.day)) {
      result--;
    }
    return result;
  }
}

class ResidentialUnit {
  const ResidentialUnit({
    required this.id,
    required this.group,
    required this.number,
    required this.occupancyType,
    required this.ownerName,
    required this.ownerDocument,
    required this.ownerPhone,
    required this.ownerEmail,
    required this.agencyName,
    required this.agencyPhone,
    required this.authorizedPeople,
    this.structureNodeId = '',
    this.history = const [],
    this.active = true,
  });

  final String id;
  final String group;
  final String number;
  final OccupancyType occupancyType;
  final String ownerName;
  final String ownerDocument;
  final String ownerPhone;
  final String ownerEmail;
  final String agencyName;
  final String agencyPhone;
  final List<AuthorizedPerson> authorizedPeople;
  final String structureNodeId;
  final List<ChangeHistoryEntry> history;
  final bool active;

  String displayName(CondominiumConfig config) =>
      '${config.groupLabel} $group · ${config.unitLabel} $number';

  ResidentialUnit copyWith({
    String? group,
    String? number,
    OccupancyType? occupancyType,
    String? ownerName,
    String? ownerDocument,
    String? ownerPhone,
    String? ownerEmail,
    String? agencyName,
    String? agencyPhone,
    List<AuthorizedPerson>? authorizedPeople,
    String? structureNodeId,
    List<ChangeHistoryEntry>? history,
    bool? active,
  }) {
    return ResidentialUnit(
      id: id,
      group: group ?? this.group,
      number: number ?? this.number,
      occupancyType: occupancyType ?? this.occupancyType,
      ownerName: ownerName ?? this.ownerName,
      ownerDocument: ownerDocument ?? this.ownerDocument,
      ownerPhone: ownerPhone ?? this.ownerPhone,
      ownerEmail: ownerEmail ?? this.ownerEmail,
      agencyName: agencyName ?? this.agencyName,
      agencyPhone: agencyPhone ?? this.agencyPhone,
      authorizedPeople: authorizedPeople ?? this.authorizedPeople,
      structureNodeId: structureNodeId ?? this.structureNodeId,
      history: history ?? this.history,
      active: active ?? this.active,
    );
  }
}
