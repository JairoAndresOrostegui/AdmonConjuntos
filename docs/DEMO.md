# Dataset demostrativo reproducible

Demo web permanente: https://admonconjuntos-qa.web.app

## Conjunto

El seed crea `demo-residencial`, “Bosques del Sol”, con torres, pisos,
apartamentos, parqueadero, portería, piscina y salón social. Incluye usuarios,
roles, organizaciones, período contable, cargos, pago aprobado, libro balanceado,
reuniones, evento, reserva e inventario.

## Cuentas

La contraseña inicial de todas las cuentas creadas por el script es `Demo01!`.
El script no cambia la contraseña ni elimina una cuenta que ya exista.

| Correo | Uso |
|---|---|
| `sys@demo.co` | Administrador del sistema; puede restablecer el demo |
| `admin@demo.co` | Administrador del conjunto |
| `ana@demo.co` | Propietaria y residente; apartamento 101 |
| `leo@demo.co` | Residente; apartamento 202 y cartera con multa borrador |
| `vigi@demo.co` | Vigilancia |

## Restablecimiento desde la aplicación

1. Ingresar como `sys@demo.co`.
2. Seleccionar el conjunto demo.
3. Pulsar el icono de reinicio en la barra superior.
4. Escribir `RESTABLECER DEMO`.

La callable Function comprueba el custom claim `systemAdmin`, elimina de forma
recursiva únicamente el documento del conjunto demo, limpia sus proyecciones de
membresía y vuelve a sembrar el escenario. Firebase Authentication no se toca.

## Restablecimiento desde consola

Solo para un operador con credenciales Admin SDK:

```bash
cd functions
npm ci
$env:GCLOUD_PROJECT="admonconjuntos"
$env:GOOGLE_APPLICATION_CREDENTIALS="C:\ruta\credencial-qa.json"
npm run demo:reset
```

No se debe guardar la credencial en Git. En cuentas inexistentes, el script las
crea con la contraseña inicial; en cuentas existentes conserva contraseña y UID.

## Invariantes verificadas automáticamente

- Correos únicos y contraseña compatible con Firebase Auth.
- Ambas proyecciones de membresía por usuario.
- Árbol de propiedad sin padres inexistentes ni ciclos.
- Importes enteros en centavos.
- Libro mayor con débitos iguales a créditos.
- Todos los documentos tenant bajo `demo-residencial`.

## Verificación contra QA

La prueba inicia sesión con los cinco perfiles y valida permisos reales contra
Authentication, Firestore y, opcionalmente, la restauración completa:

```powershell
cd functions
$env:FIREBASE_WEB_API_KEY="CLAVE_PUBLICA_WEB"
$env:GCLOUD_PROJECT="admonconjuntos"
npm run qa:verify -- --reset
```

No imprime tokens ni altera contraseñas. `--reset` solo reemplaza los datos de
`demo-residencial`; las cuentas de Authentication se conservan.
