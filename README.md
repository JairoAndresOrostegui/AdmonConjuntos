# AdmonConjuntos · Junin II

Demo publicado: https://admonconjuntos.web.app

Aplicación Flutter conectada al proyecto Firebase `admonconjuntos` para gestionar el **Conjunto Residencial Junin II**.

## Funciones incluidas

- Firebase Authentication con correo y contraseña.
- Persistencia real de perfiles, configuración y propiedades en Cloud Firestore.
- Reglas de seguridad por rol: administrador, junta y residente.
- CRUD administrativo de usuarios y cuentas de Authentication.
- Validación de correo único, documento único y mayoría de edad.
- Usuarios internos vinculados a una propiedad o usuarios externos con dirección propia.
- Estructura jerárquica con múltiples raíces y niveles ilimitados: conjuntos, sectores, torres, interiores, plantas, manzanas, casas o apartamentos.
- Las hojas habitables creadas en el árbol generan automáticamente su ficha de propiedad.
- CRUD de propiedades con propietario, ocupación, inmobiliaria, autorizados e historial.
- Gestión y creación de usuarios directamente desde cada propiedad.
- Un responsable principal por unidad para portería, recibos y comunicaciones.
- Datos de inmobiliaria en usuarios arrendatarios y respaldo de cambios sensibles.
- Auditoría administrativa de inicios de sesión y acciones importantes.
- Recuperación de contraseña por correo.
- Portales de consulta para junta y residentes.

## Cuentas de prueba

| Perfil | Correo | Contraseña | Vivienda |
|---|---|---|---|
| Administrador | `admin@juninii.demo` | `Admin123*` | Externa: Calle 45 # 20-18, Bucaramanga |
| Miembro de junta 1 | `junta1@juninii.demo` | `Junta123*` | Manzana A, Casa 01 |
| Miembro de junta 2 | `junta2@juninii.demo` | `Junta123*` | Manzana C, Casa 07 |
| Residente casa 1 | `residente1@juninii.demo` | `Residente123*` | Manzana A, Casa 01 |
| Residente casa 2 | `residente2@juninii.demo` | `Residente123*` | Manzana B, Casa 12 |

La Casa B-12 está arrendada mediante una inmobiliaria genérica. Las cuentas aparecen en **Accesos rápidos de prueba** dentro del login.

## Preparación de Firebase

Para preparar un proyecto Firebase nuevo:

1. Habilitar Authentication > Correo/Contraseña y crear Firestore.
2. Desplegar reglas y funciones.
3. Ejecutar una sola vez:

```powershell
.\scripts\bootstrap_firebase.ps1
```

El script crea las cinco cuentas de Authentication y carga los perfiles, el árbol, tres propiedades y configuración inicial. Se detiene si encuentra datos existentes; `-Force` restaura los datos genéricos y sobrescribe esos documentos.

Para actualizar una instalación anterior sin sobrescribir información se utiliza:

```powershell
.\scripts\migrate_phase1_tree.ps1
```

El proyecto actual ya está inicializado. Firestore y las funciones `manageUser` y `recordActivity` están en `southamerica-east1`. La base tiene protección contra eliminación y utiliza [firestore.rules](firestore.rules).

## Ejecutar y validar

```powershell
flutter pub get
flutter run -d chrome
```

```powershell
flutter analyze
flutter test
flutter build web
```

## Seguridad y límites actuales

- No se almacenan contraseñas en Firestore.
- Los residentes solo pueden consultar su perfil y propiedad.
- Junta puede consultar el directorio y las propiedades.
- Solo administradores pueden modificar perfiles, propiedades y configuración.
- La función `manageUser` comprueba que quien llama sea administrador y sincroniza creación, edición, contraseña, estado y eliminación entre Authentication y Firestore.
- `recordActivity` exige autenticación y solo admite cambios administrativos para perfiles administradores.
- Los últimos 100 eventos de auditoría son visibles únicamente para administradores.
- Los perfiles y propiedades guardan hasta 50 versiones anteriores de sus datos relevantes.
- Se impide eliminar la propia cuenta o dejar el sistema sin un administrador activo.
- No usar datos personales reales hasta completar políticas de privacidad, consentimiento y una estrategia externa de copias de seguridad.

## Próximos módulos

1. Copropietarios, vehículos y mascotas.
2. Cartera y estados de cuenta.
3. PQRS, comunicados y documentos.
4. Reservas y control de acceso.
5. Actas, asambleas y votaciones.
