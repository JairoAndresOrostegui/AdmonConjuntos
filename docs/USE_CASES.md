# Casos de uso y aceptación

## UC-01 Propiedad

El administrador edita datos registrales y crea niveles ilimitados. Puede
modelar zonas comunes y unidades privadas. Cada cambio registra actor y hora;
archivar no rompe asignaciones históricas.

## UC-02 Autenticación

El usuario ingresa por correo/contraseña y cambia de conjunto si pertenece a
varios. Cada consulta se autoriza nuevamente. El inicio registra plataforma,
último acceso y dispositivo. Un usuario suspendido no accede.

## UC-03 Personas y roles

El administrador invita, asigna roles y unidades con vigencia. Los roles base no
se eliminan. Se genera un QR revocable sin datos personales visibles.

## UC-04 Organización

Se crean organismos anidados con usuarios, roles, proveedor y costo fijo o
variable. Activar costo recurrente crea una regla de gasto; no crea movimientos
retroactivos sin confirmación.

## UC-05 Cartera

Se crea regla, audiencia y calendario; se previsualiza y publica. Después solo
admite ajustes. Reportes por usuario, rol, unidad y período reconcilian con el
libro mayor.

## UC-06 Junta

Se convoca, notifica, publica documentación y registra asistencia por QR. El
sistema calcula quórum con la regla versionada. Acta y decisiones quedan
relacionadas.

## UC-07 Eventos y decisiones

El organizador crea evento y formulario versionado. Solo convocados responden
en las fechas. Gastos e ingresos pasan a finanzas. Elecciones secretas separan
identidad y papeleta.

## UC-08 Inventario

Se registra bien, ubicación, componentes y custodio. Compra, venta, traslado,
mantenimiento y baja son movimientos. Reservas validan disponibilidad.

## UC-09 Pagos

El residente ve desglose, descarga recibo e inicia pago. El webhook confirma una
sola vez y aplica dinero. Pago aprobado no se modifica ni borra; devolución es
otra transacción.

## Reglas transversales

No hay acceso cruzado entre conjuntos; Functions y webhooks son idempotentes;
acciones críticas exigen motivo/acta; documentos conservan versión, hash, autor
y visibilidad; notificaciones fallidas quedan reintentables y auditadas.
