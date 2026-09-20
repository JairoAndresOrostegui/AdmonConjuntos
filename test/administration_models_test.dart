import 'package:flutter_test/flutter_test.dart';
import 'package:admon_conjuntos/features/administration/domain/administration_models.dart';

void main() {
  group('Membership', () {
    const membership = Membership(
      communityId: 'demo',
      communityName: 'Demo',
      roles: ['resident', 'owner'],
      propertyNodeIds: ['apt-101'],
      active: true,
    );

    test('matches any assigned role', () {
      expect(membership.hasAnyRole(['owner']), isTrue);
      expect(membership.hasAnyRole(['community_admin']), isFalse);
    });
  });

  test('all administration modules have unique keys', () {
    final keys = administrationModules.map((module) => module.key).toList();
    expect(keys.toSet(), hasLength(keys.length));
    expect(keys, containsAll(['property', 'users', 'finance', 'payments']));
  });

  test('module access follows membership roles', () {
    const resident = Membership(
      communityId: 'demo',
      communityName: 'Demo',
      roles: ['resident'],
      propertyNodeIds: [],
      active: true,
    );
    const admin = Membership(
      communityId: 'demo',
      communityName: 'Demo',
      roles: ['community_admin'],
      propertyNodeIds: [],
      active: true,
    );
    expect(canAccessModule(resident, 'payments'), isTrue);
    expect(canAccessModule(resident, 'users'), isFalse);
    expect(
      administrationModules.every((m) => canAccessModule(admin, m.key)),
      isTrue,
    );
  });
}
