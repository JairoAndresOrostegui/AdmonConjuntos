import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../domain/administration_models.dart';

class AdministrationRepository {
  AdministrationRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    FirebaseFunctions? functions,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _auth = auth ?? FirebaseAuth.instance,
      _functions = functions ??
          FirebaseFunctions.instanceFor(region: 'southamerica-east1');

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final FirebaseFunctions _functions;

  Stream<List<ModuleRecord>> watchModuleRecords(
    Membership membership,
    String moduleKey,
  ) {
    final communityId = membership.communityId;
    final collection = switch (moduleKey) {
      'users' => 'memberships',
      'organization' => 'organizations',
      'finance' => 'charges',
      'board' => 'meetings',
      'events' => 'events',
      'inventory' => 'inventory',
      'payments' => 'payments',
      _ => throw ArgumentError.value(moduleKey, 'moduleKey'),
    };
    Query<Map<String, dynamic>> query = _firestore
        .collection('communities')
        .doc(communityId)
        .collection(collection);
    if (moduleKey == 'payments' &&
        !membership.hasAnyRole(const [
          'community_admin',
          'system_admin',
          'board_member',
        ])) {
      query = query.where('payerUid', isEqualTo: _auth.currentUser!.uid);
    }
    return query
        .limit(100)
        .snapshots(includeMetadataChanges: true)
        .map(
          (snapshot) => snapshot.docs
              .map(
                (doc) => ModuleRecord(
                  id: doc.id,
                  data: doc.data(),
                  fromCache: snapshot.metadata.isFromCache,
                ),
              )
              .toList(),
        );
  }

  Future<Map<String, dynamic>> resetDemo() async {
    final result = await _functions.httpsCallable('resetDemo').call({
      'confirmation': 'RESTABLECER DEMO',
    });
    return Map<String, dynamic>.from(result.data as Map);
  }

  Stream<List<Membership>> watchMemberships(String uid) => _firestore
      .collection('users')
      .doc(uid)
      .collection('memberships')
      .where('active', isEqualTo: true)
      .snapshots()
      .map(
        (snapshot) =>
            snapshot.docs.map(Membership.fromDocument).toList()
              ..sort((a, b) => a.communityName.compareTo(b.communityName)),
      );

  Stream<Community?> watchCommunity(String communityId) => _firestore
      .collection('communities')
      .doc(communityId)
      .snapshots()
      .map((doc) => doc.exists ? Community.fromDocument(doc) : null);

  Stream<List<PropertyNode>> watchPropertyNodes(String communityId) =>
      _firestore
          .collection('communities')
          .doc(communityId)
          .collection('propertyNodes')
          .orderBy('order')
          .snapshots()
          .map(
            (snapshot) => snapshot.docs.map(PropertyNode.fromDocument).toList(),
          );

  Future<void> updateCommunity(
    String communityId, {
    required String name,
    required String address,
    required String deedNumber,
    required String propertyNumber,
    required String taxId,
  }) async {
    final data = <String, dynamic>{
      'name': name.trim(),
      'address': address.trim(),
      'deedNumber': deedNumber.trim(),
      'propertyNumber': propertyNumber.trim(),
      'taxId': taxId.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
      'updatedBy': _auth.currentUser!.uid,
    };
    await _firestore
        .collection('communities')
        .doc(communityId)
        .set(data, SetOptions(merge: true));
    await _audit(communityId, 'community.updated', communityId, data);
  }

  Future<void> createPropertyNode(
    String communityId, {
    required String name,
    required String kind,
    required String code,
    required String? parentId,
    required bool isCommonArea,
    required int order,
  }) async {
    final ref = _firestore
        .collection('communities')
        .doc(communityId)
        .collection('propertyNodes')
        .doc();
    final data = <String, dynamic>{
      'name': name.trim(),
      'kind': kind.trim().toLowerCase(),
      'code': code.trim(),
      'parentId': parentId,
      'isCommonArea': isCommonArea,
      'order': order,
      'active': true,
      'createdAt': FieldValue.serverTimestamp(),
      'createdBy': _auth.currentUser!.uid,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    final batch = _firestore.batch();
    batch.set(ref, data);
    _addAuditToBatch(batch, communityId, 'property_node.created', ref.id, data);
    await batch.commit();
  }

  Future<void> archivePropertyNode(
    String communityId,
    PropertyNode node,
  ) async {
    final ref = _firestore
        .collection('communities')
        .doc(communityId)
        .collection('propertyNodes')
        .doc(node.id);
    final batch = _firestore.batch();
    batch.update(ref, {
      'active': false,
      'updatedAt': FieldValue.serverTimestamp(),
      'updatedBy': _auth.currentUser!.uid,
    });
    _addAuditToBatch(batch, communityId, 'property_node.archived', node.id, {
      'name': node.name,
      'kind': node.kind,
    });
    await batch.commit();
  }

  Future<void> _audit(
    String communityId,
    String action,
    String entityId,
    Map<String, dynamic> changes,
  ) async {
    final batch = _firestore.batch();
    _addAuditToBatch(batch, communityId, action, entityId, changes);
    await batch.commit();
  }

  void _addAuditToBatch(
    WriteBatch batch,
    String communityId,
    String action,
    String entityId,
    Map<String, dynamic> changes,
  ) {
    final ref = _firestore
        .collection('communities')
        .doc(communityId)
        .collection('auditLogs')
        .doc();
    batch.set(ref, {
      'action': action,
      'entityId': entityId,
      'actorUid': _auth.currentUser!.uid,
      'changes': changes,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
