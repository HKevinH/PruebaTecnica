# Prueba Tecnica Delphi

Aplicacion en Delphi con:
- `ServidorPrueba.exe`: servidor remoto y acceso a datos.
- `ClientePrueba.exe`: presentacion y logica de negocio.
- `BD\prueba.db`: base de datos SQLite.

## Requisitos
- Delphi 10 o superior.
- Windows con acceso local a `127.0.0.1:8080`.
- No renombrar las carpetas `Cliente`, `Servidor` y `BD`.

## Estructura
- `Cliente`: formulario principal, logica de negocio y cliente HTTP.
- `Servidor`: servicio remoto HTTP y creacion/verificacion de la BD.
- `BD\script_bd.sql`: script para crear la base de datos.

## Como ejecutar
1. Abre y compila `D:\Projects\Servidor\ServidorPrueba.dproj`.
2. Ejecuta `ServidorPrueba.exe`.
3. Verifica que muestre estado correcto y que la API quede activa en `http://127.0.0.1:8080`.
4. Abre y compila `D:\Projects\Cliente\ClientePrueba.dproj`.
5. Ejecuta `ClientePrueba.exe`.
6. Pulsa `Conectar BD` dentro del cliente.

## Orden correcto
- Primero el servidor.
- Luego el cliente.

## Funcionalidades
- Calculo de salario semanal.
- CRUD de clientes.
- CRUD de productos.
- CRUD de facturas.
- CRUD de detalle de factura.

## Reglas del salario
- Hasta 48 horas: `25000` por hora.
- Mas de 48 horas: `35000` por hora extra.

## Base de datos
- El servidor crea o repara automaticamente `BD\prueba.db`.
- Si quieres crearla manualmente, usa `BD\script_bd.sql`.

## Notas
- Si ves `Ruta no encontrada`, normalmente significa que el servidor no esta ejecutandose o que estas usando un exe viejo.
- Si Delphi muestra mensajes de archivos generados viejos, haz `Clean` y luego `Build`.

## Entrega
- Adjunta el codigo fuente de `Cliente` y `Servidor`.
- Adjunta `BD\script_bd.sql`.
- Si te lo piden, adjunta tambien `BD\prueba.db`.
