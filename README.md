# Administración de conjuntos

Aplicación Flutter + Firebase multi-conjunto. Cada dato de negocio se aísla por
`communityId`; un usuario puede pertenecer a varios conjuntos y propiedades.

QA permanente: https://admonconjuntos-qa.web.app

## Ejecutar

```bash
flutter pub get
flutter run -d chrome
```

Un frontend dedicado se genera con:

```bash
flutter build web --release --dart-define=COMMUNITY_ID=demo-residencial
```

## Calidad

```bash
flutter analyze
flutter test
cd functions
npm ci
npm test
```

Las reglas se prueban con Emulator Suite. El dataset reproducible y las cuentas
demo están descritos en [docs/DEMO.md](docs/DEMO.md).

## Documentación

- [Arquitectura](docs/ARCHITECTURE.md)
- [Modelo de datos](docs/DATA_MODEL.md)
- [Casos de uso](docs/USE_CASES.md)
- [Puesta en marcha](docs/BOOTSTRAP.md)
- [Manuales](docs/USER_MANUALS.md)
- [Plan de pruebas](docs/TEST_PLAN.md)

Las reglas y Functions no deben desplegarse a un proyecto sin confirmar primero
el alias QA. El reinicio demo elimina solamente `communities/demo-residencial`
y sus proyecciones de membresía; nunca elimina usuarios de Firebase Auth.
