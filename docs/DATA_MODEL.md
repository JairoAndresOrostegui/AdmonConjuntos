# Modelo de datos

## Colecciones

```text
users/{uid}
  memberships/{communityId}
  devices/{deviceId}
communities/{communityId}
  memberships/{uid}
  roles/{roleId}
  propertyNodes/{nodeId}
  organizations/{organizationId}
  charges/{chargeId}
  payments/{paymentId}
  ledgerEntries/{entryId}
  accountingPeriods/{periodId}
  meetings/{meetingId}/attendees/{uid}
  events/{eventId}/responses/{responseId}
  inventory/{assetId}/movements/{movementId}
  auditLogs/{logId}
```

Las dos copias de membresía tienen propósitos distintos: la del usuario resuelve
sus tenants al iniciar; la del conjunto administra el padrón. Se actualizan
juntas exclusivamente desde backend.

## Árbol de propiedad

`propertyNodes` tiene `name`, `kind`, `code`, `parentId`, `order`,
`isCommonArea`, `active`, `createdAt`, `createdBy` y `updatedAt`. `parentId`
nulo marca una raíz. Permite torre → interior → piso → apartamento, manzana →
casa o cualquier combinación sin migrar el esquema.

Habitantes y propietarios se enlazan mediante asignaciones con `validFrom`,
`validTo`, tipo de tenencia y porcentaje, no dentro del nodo. Así se conserva
la historia.

## Identidad, organización y roles

Una membresía contiene `communityId`, `communityName`, `roles`,
`propertyNodeIds` y `active`. Los dispositivos guardan token FCM, plataforma,
versión, `lastSeenAt` y estado. Organizaciones anidadas representan junta,
comités, vigilancia, aseo, jardinería o empresas. Un rol dinámico referencia la
organización y permisos; un contrato recurrente genera obligaciones mediante
plantillas.

## Finanzas

`charges` es una obligación individual, aunque nazca de una regla masiva.
Contiene componentes, valor original, saldo, vencimiento, período, destinatario
y estado. `payments` contiene intento, referencia del proveedor, total y
aplicaciones. Al aprobar, una Function crea asientos de doble partida. Exenciones
y reducciones son ajustes con motivo y `meetingId`, nunca reemplazos del cargo.

## Reuniones, eventos e inventario

- Reunión: convocatoria, audiencia, documentos, quórum versionado y asistentes.
- Formulario: esquema versionado; una respuesta conserva la versión contestada.
- Evento/reserva: recurso, intervalo, tarifa, depósito, gastos e ingresos.
- Activo: ubicación, componentes, costo, estado y movimientos append-only.

## Convenciones

Timestamps del servidor en UTC; presentación `America/Bogota`; importes enteros
en centavos; fechas civiles `YYYY-MM-DD`; estados explícitos; sin borrado físico
de entidades de negocio.
