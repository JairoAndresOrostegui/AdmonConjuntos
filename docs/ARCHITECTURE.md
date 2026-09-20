# Arquitectura de administración residencial

## Decisiones principales

El producto es multi-tenant: un único proyecto Firebase atiende múltiples
frontends y conjuntos. `communityId` es la frontera de seguridad. Ninguna
consulta de negocio puede omitirla y las reglas verifican una membresía activa
en `users/{uid}/memberships/{communityId}`.

Flutter se organiza por funcionalidades. Cada módulo tendrá `domain`, `data` y
`presentation`; la interfaz no conoce rutas físicas de Firestore fuera de sus
repositorios. Esto permite sustituir Firebase o exponer una API sin reescribir
las pantallas.

```text
Frontend por conjunto / app general
              │
        Firebase Auth
              │
   membresía + roles + communityId
              │
 ┌────────────┼─────────────┐
 Firestore   Storage     Functions
 datos       archivos     invariantes, pagos,
 por tenant  por tenant   avisos y contabilidad
```

Cada frontend puede fijar un conjunto por configuración de build o usar el
selector global. La autorización nunca depende de esa configuración: siempre
se vuelve a validar en el backend.

## Capas y responsabilidades

- Presentación: pantallas, validación inmediata y navegación responsive.
- Dominio: entidades, estados y reglas que no dependen de Firebase.
- Datos: repositorios Firestore/Auth/Storage/Messaging.
- Backend confiable: Cloud Functions para operaciones privilegiadas, asientos,
  creación de usuarios, claims, webhook de pasarela y notificaciones.
- Seguridad: reglas Firestore/Storage, App Check y roles. La UI no es una
  barrera de seguridad.

## Identidad y autorización

Los roles inamovibles son `resident`, `owner` y `community_admin`;
`system_admin` es un custom claim global. Los demás roles viven en
`communities/{communityId}/roles` y contienen permisos. Una persona puede tener
varias membresías, roles y unidades.

El QR no contiene datos personales: contiene un token aleatorio, revocable y
firmado por backend. Escanearlo resuelve la identidad solo para un usuario con
permiso y deja auditoría.

## Integridad financiera

- Dinero como entero en centavos y moneda ISO (`COP`).
- Un cargo publicado no se edita; se crea un ajuste o reverso relacionado.
- Un pago aprobado no se edita ni elimina.
- Un período cerrado es inmutable.
- El libro mayor solo lo escribe Admin SDK en una transacción.
- Webhooks idempotentes por `providerEventId`.
- Toda aprobación conserva actor, fecha, motivo y acta que la autoriza.

## Auditoría

Los cambios normales generan `auditLogs` en el mismo batch. En operaciones
críticas, una Function crea log y entidad en una transacción. Los logs son
append-only. Cloud Logging debe registrar correlación, latencia y errores.

## Estado implementado

- `/admin`, Auth por correo/contraseña y cierre de sesión.
- Selector de conjunto, RBAC base y shell responsive.
- Datos de propiedad y árbol recursivo sin profundidad predefinida.
- Archivado sin borrado y auditoría en batch.
- Reglas versionadas para Firestore y Storage.
