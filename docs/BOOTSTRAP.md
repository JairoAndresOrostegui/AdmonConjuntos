# Puesta en marcha

## Local

Se necesita Flutter estable, Firebase CLI y acceso al proyecto `admonconjuntos`.
Authentication debe tener habilitado correo/contraseña.

```bash
flutter pub get
flutter run -d chrome --web-port 5000
```

Abrir `http://localhost:5000/admin`.

## Primer administrador

No existe auto-registro para impedir que alguien se apropie de un conjunto.

1. Crear/localizar usuario en Firebase Authentication y copiar su `uid`.
2. Crear `communities/{communityId}` con `name`, `address`, `createdAt`.
3. Crear `users/{uid}` con sus datos básicos.
4. Crear `users/{uid}/memberships/{communityId}`:

```json
{
  "communityId": "mi-conjunto",
  "communityName": "Mi conjunto",
  "roles": ["community_admin"],
  "propertyNodeIds": [],
  "active": true
}
```

5. Crear la copia `communities/{communityId}/memberships/{uid}`.
6. Desplegar desde un entorno autorizado:

```bash
firebase deploy --only firestore:rules,firestore:indexes,storage
```

En producción los pasos 2–5 serán una callable Function exclusiva para
`systemAdmin`, con batch y auditoría. Nunca se asignan claims desde el cliente.

## Frontend dedicado

El backend sigue siendo único. Cada build puede recibir `COMMUNITY_ID` por
`--dart-define`, ocultar el selector y exigir esa membresía. La regla Firestore,
no el parámetro, garantiza el aislamiento.

```bash
flutter build web --dart-define=COMMUNITY_ID=mi-conjunto
```

## Lista previa a producción

- App Check en web, Android e iOS.
- Dominios autorizados, MFA de administradores y política de claves.
- Functions para invitaciones, login, FCM, contabilidad, pagos y QR.
- Backups de Firestore y retención de auditoría.
- Emulator Suite con pruebas de acceso cruzado.
- Pasarela colombiana con firma de webhooks verificada en servidor.

> Storage debe inicializarse una vez desde Firebase Console antes de poder
> desplegar `storage.rules`. Firestore, Authentication, Functions y Hosting no
> dependen de ese paso.
