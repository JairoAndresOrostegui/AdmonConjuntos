# AdmonConjuntos

Base Flutter para la gestion del `Conjunto Residencial Junin II`.

## Estado actual

- Login inicial con redireccion por rol
- Roles demo: `administrador`, `junta`, `usuario`
- Paginas placeholder para junta y usuario
- Panel administrativo con navegacion por iconos
- CRUD local de usuarios sin conexion aun a Firestore

## Cuentas demo

- `admin@juninii.com` / `admin123`
- `junta@juninii.com` / `junta123`
- `usuario@juninii.com` / `usuario123`

## Comandos locales utiles

```powershell
.\fclean.cmd
.\fanalyze.cmd
```

## Siguiente fase

- Configurar Firebase para `web`, `android` e `ios`
- Integrar autenticacion y persistencia real
- Definir el modelo final de usuarios y propiedades
