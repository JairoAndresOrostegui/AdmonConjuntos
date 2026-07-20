import 'package:admon_conjuntos/data/demo_repository.dart';
import 'package:admon_conjuntos/data/app_repository.dart';
import 'package:admon_conjuntos/models/domain_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DemoRepository', () {
    test('modela propiedades dentro de un árbol jerárquico', () {
      final repository = DemoRepository.seeded();

      expect(repository.structureNodes, hasLength(7));
      expect(
        repository.unitDisplayName(repository.unitById('UNIT-B-12')!),
        'Conjunto Junin II · Manzana B · Casa 12',
      );
    });

    test('mantiene un solo responsable principal por propiedad', () async {
      final repository = DemoRepository.seeded();
      final junta = repository.userById('USR-JUNTA-1')!;

      await repository.saveUser(junta.copyWith(isPrimary: true));

      final principals = repository.users
          .where((user) => user.unitId == 'UNIT-A-01' && user.isPrimary)
          .toList();
      expect(principals, hasLength(1));
      expect(principals.single.id, 'USR-JUNTA-1');
    });
    test('incluye cinco usuarios y tres propiedades de prueba', () {
      final repository = DemoRepository.seeded();

      expect(repository.users, hasLength(5));
      expect(repository.units, hasLength(3));
      expect(
        repository.users.where((user) => user.role == UserRole.boardMember),
        hasLength(2),
      );
      expect(
        repository.users.where((user) => user.role == UserRole.resident),
        hasLength(2),
      );
    });

    test(
      'autentica una cuenta válida y rechaza una clave incorrecta',
      () async {
        final repository = DemoRepository.seeded();
        final auth = DemoAuthService(repository);

        expect(
          await auth.signIn('ADMIN@JUNINII.DEMO', 'Admin123*'),
          'USR-ADMIN',
        );
        expectLater(
          auth.signIn('admin@juninii.demo', 'incorrecta'),
          throwsA(isA<AuthFailure>()),
        );
      },
    );

    test('crea, actualiza y elimina un usuario', () async {
      final repository = DemoRepository.seeded();
      final originalCount = repository.users.length;
      final user = ResidentUser(
        id: 'USR-TEST',
        firstName: 'Usuario',
        lastName: 'Prueba',
        documentType: DocumentType.citizenshipId,
        documentNumber: '99999999',
        birthDate: DateTime(1990, 1, 1),
        email: 'usuario.prueba@demo.com',
        phone: '3000000000',
        emergencyContact: '3100000000',
        role: UserRole.resident,
        residencyStatus: ResidencyStatus.tenant,
        unitId: repository.units.first.id,
        externalAddress: '',
      );

      await repository.saveUser(user, initialPassword: 'Prueba123*');
      expect(repository.users, hasLength(originalCount + 1));
      await repository.saveUser(user.copyWith(firstName: 'Actualizado'));
      expect(repository.userById(user.id)?.firstName, 'Actualizado');
      expect(await repository.deleteUser(user.id), isTrue);
      expect(repository.users, hasLength(originalCount));
    });

    test(
      'impide eliminar una propiedad que tiene usuarios vinculados',
      () async {
        final repository = DemoRepository.seeded();
        final linkedUnit = repository.units.first;

        expect(await repository.deleteUnit(linkedUnit.id), isFalse);
        expect(repository.unitById(linkedUnit.id), isNotNull);
      },
    );
  });
}
