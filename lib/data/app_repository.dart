import '../models/domain_models.dart';

abstract class AppRepository {
  CondominiumConfig get config;
  List<ResidentUser> get users;
  List<ResidentialUnit> get units;
  List<StructureNode> get structureNodes;
  List<AuditLogEntry> get auditLogs;

  Future<void> load();
  ResidentUser? userById(String id);
  ResidentialUnit? unitById(String? id);
  StructureNode? structureNodeById(String? id);
  String structurePath(String? nodeId);
  String unitDisplayName(ResidentialUnit unit);
  bool emailExists(String email, {String? exceptId});
  bool documentExists(String document, {String? exceptId});
  bool unitAddressExists(String group, String number, {String? exceptId});
  Future<void> saveUser(ResidentUser user, {String? initialPassword});
  Future<bool> deleteUser(String id);
  Future<void> saveUnit(ResidentialUnit unit);
  Future<bool> deleteUnit(String id);
  Future<void> saveStructureNode(StructureNode node);
  Future<bool> deleteStructureNode(String id);
  Future<void> saveConfig(CondominiumConfig value);
  Future<void> recordLogin();
  String nextId(String prefix);
}

abstract class AuthService {
  String? get currentUserId;
  Stream<String?> get authStateChanges;
  Future<String> signIn(String email, String password);
  Future<void> signOut();
  Future<void> sendPasswordReset(String email);
}

class AuthFailure implements Exception {
  const AuthFailure(this.message);
  final String message;

  @override
  String toString() => message;
}
