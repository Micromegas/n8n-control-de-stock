# N8N Control de Stock

Laboratorio local para administrar existencias y movimientos de inventario con **n8n**, **PostgreSQL** y **Metabase**. Incluye avisos de stock por Telegram.

## Componentes

| Servicio | Función | Dirección local |
| --- | --- | --- |
| n8n | Automatizaciones y formularios | <http://localhost:5678> |
| PostgreSQL | Productos y movimientos | `localhost:5432` |
| Metabase | Consultas y tableros | <http://localhost:3000> |

Docker Compose crea las bases `n8n`, `stock_control` y `metabase_app`. El esquema y los datos iniciales de inventario se cargan desde `init/01-stock-db.sql` al crear por primera vez el volumen de PostgreSQL.

## Puesta en marcha

Requisitos: Docker Desktop con Docker Compose y PowerShell.

1. Cloná el repositorio y abrí PowerShell en la carpeta del proyecto.
2. Creá el archivo local de configuración:

   ```powershell
   Copy-Item .env.example .env
   ```

3. Editá `.env`: definí una contraseña propia para PostgreSQL y una clave aleatoria para `N8N_ENCRYPTION_KEY`. No compartas ni publiques ese archivo.
4. Iniciá los servicios:

   ```powershell
   docker compose up -d
   docker compose ps
   ```

5. Abrí n8n y completá su configuración inicial. En Metabase, agregá la base de datos PostgreSQL usando `postgres` como host, puerto `5432`, base `stock_control` y las credenciales definidas en `.env`.

> El script de inicialización de PostgreSQL se ejecuta solamente cuando se crea el volumen por primera vez. Si ya existe un volumen, cambiar el SQL no vuelve a cargar ni actualiza automáticamente la base.

## Modelo de inventario

- `products`: catálogo, SKU, categoría y mínimo de stock.
- `stock_movements`: registro de entradas y salidas.
- `current_stock`: vista que calcula el saldo a partir de los movimientos.
- `stock_alerts`: vista con los productos cuyo saldo está en el mínimo o por debajo.

El SQL incluye productos y movimientos ficticios para practicar. También se puede conectar DBeaver a `localhost:5432`, base `stock_control`, usando el usuario y la contraseña de `.env`.

## Automatizaciones

El laboratorio incluye flujos de n8n para:

- Consultar productos que requieren reposición y enviar un resumen por Telegram.
- Registrar movimientos por webhook con una clave en el encabezado `x-stock-key`.
- Registrar movimientos desde un formulario y notificar por Telegram cuando una salida cruza el mínimo o una entrada hace que el stock lo supere.

Los flujos exportados como JSON están en `workflows/` y se pueden importar en otra instancia de n8n. Después de importarlos, asigná las credenciales de PostgreSQL y Telegram de esa instancia y configurá el chat de destino. Las credenciales y el chat de Telegram son propios de cada instalación y no deben publicarse.

## Capturas

![Tablero de Metabase](docs/capturas/MetaBase-Control_Stock_1.png)

![Tablero de Metabase](docs/capturas/MetaBase-Control_Stock_2.png)

![Consulta de alertas de stock](docs/capturas/Consultar%20alertas%20de%20stock.png)

![Registro de movimiento por webhook](docs/capturas/Registrar%20movimiento%20de%20stock.png)

![Registro de movimiento desde formulario](docs/capturas/Registrar%20movimiento%20desde%20formulario.png)

![Aviso recibido en Telegram](docs/capturas/Telegram.png)

## Datos y seguridad

- `.env` y `OtrosDatos.txt` contienen configuración local y están excluidos de Git.
- Usá valores propios en `.env`; los valores del archivo de ejemplo son marcadores y deben reemplazarse.
- Configurá en n8n la credencial del bot de Telegram y el chat de destino antes de ejecutar las ramas de notificación.
- La clave del webhook se envía como `x-stock-key`; usá una clave propia en tu instancia.
- Este Compose está pensado para un laboratorio local. No expongas los servicios directamente a Internet.

## Licencia

Distribuido bajo la licencia MIT. Consultá el archivo `LICENSE` para ver los términos.

## Detener los servicios

Detener los contenedores y conservar los datos:

```powershell
docker compose down
```

Reiniciar el laboratorio desde cero elimina los volúmenes persistentes, incluidos los flujos de n8n y las bases de datos:

```powershell
docker compose down -v
```
