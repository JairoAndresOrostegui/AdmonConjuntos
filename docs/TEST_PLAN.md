# Plan de pruebas QA

## Automatizadas

| Área | Cobertura |
|---|---|
| Dart | modelos, roles, catálogo modular y mensajes de error seguros |
| Widgets | viewport móvil, tarjetas responsive, caché sin red, vacío y reintento |
| Node | integridad del dataset, árbol, membresías y balance contable |
| Firestore Rules | acceso público denegado, aislamiento tenant, RBAC, cartera propia e inmutabilidad de pagos |
| Builds | Web release y APK release |

Comandos:

```bash
flutter analyze
flutter test --coverage
flutter build web --release
flutter build apk --release
firebase emulators:exec --only firestore --project admonconjuntos "cd functions && npm test"
```

QA publicada: https://admonconjuntos-qa.web.app (`/admin` también debe responder
HTTP 200 por la reescritura SPA).

## Prueba física guiada

Restablecer el demo antes de comenzar y ejecutar estos casos en navegador ancho,
navegador de 390 px y un teléfono Android.

### Sesión y red

1. Probar contraseña incorrecta, cuenta válida y cierre de sesión.
2. Desconectar red con sesión activa: la app debe mostrar caché o mensaje seguro,
   nunca una traza técnica ni pantalla en blanco.
3. Reconectar y pulsar Reintentar; los datos deben actualizarse sin reiniciar.
4. Revocar la sesión desde Firebase y verificar retorno a login.

### Permisos

1. `sys@demo.co`: ve reinicio y todos los datos del demo.
2. `admin@demo.co`: edita propiedad pero no ve el botón de reinicio global.
3. `ana@demo.co`: no ve acciones administrativas y solo consulta su cartera.
4. `leo@demo.co`: no puede consultar cargos de Ana usando URL o SDK.
5. `vigi@demo.co`: solo ve módulos permitidos cuando se aplique el catálogo fino.

### Multi-conjunto

1. Crear una segunda membresía de prueba y alternar conjunto.
2. Confirmar que árbol, usuarios, finanzas y eventos cambian juntos.
3. Compilar con `COMMUNITY_ID=demo-residencial`: no debe aparecer selector.
4. Ingresar con usuario sin membresía: debe mostrarse acceso denegado.

### Propiedad

1. Recorrer Torre A → Piso 1 → Apartamento 101.
2. Crear nivel raíz y tres subdivisiones; recargar y verificar orden.
3. Archivar un nodo; debe permanecer en historia y no borrarse.
4. Probar formularios vacíos, teclado móvil y cierre de diálogo.

### Módulos y datos demo

Verificar las cinco personas, cuatro organizaciones, cuatro cargos, pago
aprobado, dos asientos balanceados, dos reuniones, dos eventos y cinco activos.
Los importes deben verse en COP y sin decimales inconsistentes.

### Reinicio

1. Cambiar datos del conjunto demo.
2. Intentar reinicio como administrador de conjunto: debe denegarse.
3. Reiniciar como sistema y confirmar que retorna el escenario original.
4. Confirmar que los cinco UID de Authentication siguen existiendo.
5. Ejecutar dos reinicios consecutivos: no deben duplicarse registros.

## Criterio de salida

Análisis sin advertencias, todas las pruebas verdes, builds Web/APK exitosos,
reglas validadas en emulador, cero overflow visual, aislamiento tenant probado y
reinicio idempotente. Los módulos aún descritos como roadmap no se consideran
terminados hasta implementar sus escrituras y flujos completos.
