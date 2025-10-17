# Laboratorio 1: Sistema de Base de Datos Federada (SBDF)

## Descripción
Implementación de un Sistema de Base de Datos Federada (SBDF) utilizando PostgreSQL con Foreign Data Wrappers (FDW) para integrar múltiples fuentes de datos heterogéneas.

## Arquitectura
![alt text](image.png)

## 🔧 Prerrequisitos

- **Docker** y **Docker Compose** instalados
- **8 GB RAM** recomendados
- Sistema operativo: Windows/macOS/Linux
- Cliente PostgreSQL (opcional, para conexión desde host)

### Verificar instalación de Docker

```bash
docker --version
docker compose version
```

## Instalación y Ejecución

### 1. Descargar el proyecto

Si tienes el proyecto como ZIP, descomprímelo
O clona el repositorio si está en Git
cd sbdf-lab

### 2. Estructura del proyecto

```
sbdf-lab/
├── README.md                    # Este archivo
├── docker-compose.yml           # Configuración de contenedores
├── init/                        # Scripts de inicialización
│   ├── federator/
│   │   └── 01_enable_fdw.sql
│   ├── pg/
│   │   ├── 01_schema.sql
│   │   ├── 02_load.sql
│   │   └── orders_pg.csv
│   └── mysql-pg/
│       ├── 01_schema.sql
│       └── 02_load.sql
└── scripts/                     # Scripts SQL organizados
    ├── 01_setup_federator.sql
    ├── 02_consultas_prueba.sql
    ├── 03_indices.sql
    ├── 04_rendimiento.sql
    └── 05_ejercicios.sql
```

### 3. Levantar la infraestructura

```
docker compose up -d
```


Salida esperada:
```
[+] Running 3/3
 ✔ Container pg_federator  Started
 ✔ Container pg_source     Started
 ✔ Container pg_source2    Started
```

### 4. Verificar que los contenedores estén corriendo

```
docker ps
```

Deberías ver 3 contenedores:

```
CONTAINER ID | IMAGE | PORTS | NAMES
xxxxx | paradedb/paradedb:latest | 0.0.0.0:5433->5432/tcp | pg_federator
xxxxx | postgres:16 | 0.0.0.0:5434->5432/tcp | pg_source
xxxxx | postgres:16 | 0.0.0.0:5435->5432/tcp | pg_source2
```

### 5. Verificar datos en las fuentes

Verificar pg_source:

```
docker exec -it pg_source psql -U srcuser -d ventas_pg -c "SELECT * FROM orders_pg;"
```

Verificar pg_source2:

```
docker exec -it pg_source2 psql -U srcuser2 -d ventas_mysql -c "SELECT * FROM orders_mysql;"
```

### 6. Configurar el federador

```
docker exec -it pg_federator psql -U feduser -d globaldb
```

Dentro de PostgreSQL, ejecuta los comandos de configuración:

-- Conexión a PostgreSQL remoto

```
CREATE SERVER pg_remote_srv
  FOREIGN DATA WRAPPER postgres_fdw
  OPTIONS (host 'pg_source', dbname 'ventas_pg', port '5432');

CREATE USER MAPPING FOR feduser
  SERVER pg_remote_srv
  OPTIONS (user 'srcuser', password 'srcpass');

IMPORT FOREIGN SCHEMA public
  LIMIT TO (orders_pg)
  FROM SERVER pg_remote_srv INTO public;
```

-- Conexión a PostgreSQL 2 (MySQL simulado)

```
CREATE SERVER mysql_remote_srv
  FOREIGN DATA WRAPPER postgres_fdw
  OPTIONS (host 'pg_source2', dbname 'ventas_mysql', port '5432');

CREATE USER MAPPING FOR feduser
  SERVER mysql_remote_srv
  OPTIONS (user 'srcuser2', password 'srcpass2');

IMPORT FOREIGN SCHEMA public
  LIMIT TO (orders_mysql)
  FROM SERVER mysql_remote_srv INTO public;

-- Vista global (GAV)
CREATE OR REPLACE VIEW global_orders AS
SELECT 
    order_id, 
    customer_id, 
    channel, 
    amount, 
    order_date, 
    'pg' AS source_system
FROM orders_pg
UNION ALL
SELECT 
    order_id, 
    customer_id, 
    channel, 
    amount, 
    order_date, 
    'mysql_simulated' AS source_system
FROM orders_mysql;
```

-- Verificación
```
SELECT * FROM global_orders ORDER BY order_date;
```

¡Listo! Ahora tienes el SBDF funcionando.

---

## Consultas Principales

### Ver todas las órdenes federadas

```
SELECT * FROM global_orders ORDER BY order_date;
```

### Top ventas por canal

```
SELECT channel, ROUND(SUM(amount),2) AS total_amount, COUNT(*) AS n_orders
FROM global_orders
GROUP BY channel
ORDER BY total_amount DESC;
```

### Ventas por fecha con filtro

```
SELECT order_date, SUM(amount) AS total
FROM global_orders
WHERE order_date BETWEEN DATE '2025-09-01' AND DATE '2025-09-05'
GROUP BY order_date
ORDER BY order_date;
```

### Origen de datos

```
SELECT source_system, COUNT(*) as total_orders, ROUND(SUM(amount),2) as total_amount
FROM global_orders 
GROUP BY source_system;
```

### Clientes con gasto > 100

```
SELECT customer_id, ROUND(SUM(amount),2) AS spent
FROM global_orders
GROUP BY customer_id
HAVING SUM(amount) > 100
ORDER BY spent DESC;
```
---

## Optimización: Crear Índices

### En pg_source (Fuente 1)

```
docker exec -it pg_source psql -U srcuser -d ventas_pg -c "
CREATE INDEX idx_orders_pg_date ON orders_pg(order_date);
CREATE INDEX idx_orders_pg_channel ON orders_pg(channel);
CREATE INDEX idx_orders_pg_customer ON orders_pg(customer_id);
"
```

### En pg_source2 (Fuente 2)

```
docker exec -it pg_source2 psql -U srcuser2 -d ventas_mysql -c "
CREATE INDEX idx_orders_mysql_date ON orders_mysql(order_date);
CREATE INDEX idx_orders_mysql_channel ON orders_mysql(channel);
CREATE INDEX idx_orders_mysql_customer ON orders_mysql(customer_id);
"
```
---

## Análisis de Rendimiento

### Ejecutar EXPLAIN ANALYZE

Conéctate al federador:

```
docker exec -it pg_federator psql -U feduser -d globaldb
```

Ejecuta:

```
\timing on
```

```
EXPLAIN (ANALYZE, VERBOSE, BUFFERS)
SELECT order_date, SUM(amount) AS total
FROM global_orders
WHERE order_date BETWEEN DATE '2025-09-01' AND DATE '2025-09-05'
GROUP BY order_date
ORDER BY order_date;
```

Observa:
- Tiempo de ejecución (Execution Time)
- Evidencia de pushdown (el filtro se envía a las fuentes remotas)
- Plan de ejecución distribuido

---

## Modelo Global y Mapeos (GAV)

### Esquema Global

```
Order
├── order_id (PK)
├── customer_id
├── channel
├── amount
├── order_date
└── source_system (atributo virtual)
```

### Mapeo GAV (Global-As-View)

```
global_orders(order_id, customer_id, channel, amount, order_date, source_system) :=
  SELECT order_id, customer_id, channel, amount, order_date, 'pg' AS source_system
  FROM orders_pg
  UNION ALL
  SELECT order_id, customer_id, channel, amount, order_date, 'mysql_simulated' AS source_system
  FROM orders_mysql
```

Explicación:
- La vista global se define como consulta sobre las fuentes locales
- Enfoque GAV: fácil de entender, las fuentes se unen directamente
- El mediador reescribe las consultas hacia las fuentes correspondientes

---

## Ejercicios Implementados

### A.2: Vista de órdenes web

```
CREATE OR REPLACE VIEW global_web_orders AS
SELECT 
    order_date,
    SUM(amount) as daily_total,
    COUNT(*) as daily_orders
FROM global_orders
WHERE channel = 'web'
GROUP BY order_date
ORDER BY order_date;
```

-- Consultar
```
SELECT * FROM global_web_orders;
```

### A.3: Vista con currency armonizada

```
CREATE OR REPLACE VIEW global_orders_v2 AS
SELECT 
    order_id, 
    customer_id,
    channel,
    amount,
    order_date,
    'USD' AS currency,
    'pg' AS source_system
FROM orders_pg
UNION ALL
SELECT 
    order_id, 
    customer_id,
    channel,
    amount,
    order_date,
    COALESCE(currency, 'USD') AS currency,
    'mysql_simulated' AS source_system
FROM orders_mysql;
```

-- Consultar
```
SELECT * FROM global_orders_v2;
```

### B.2: Control de calidad de datos

```
CREATE OR REPLACE VIEW data_quality_report AS
SELECT 
    order_id,
    customer_id,
    amount,
    order_date,
    source_system,
    CASE 
        WHEN amount < 0 THEN 'Monto negativo'
        WHEN amount IS NULL THEN 'Monto nulo'
        WHEN amount = 0 THEN 'Monto en cero'
        WHEN order_date IS NULL THEN 'Fecha nula'
        WHEN customer_id IS NULL THEN 'Cliente nulo'
        WHEN order_date > CURRENT_DATE THEN 'Fecha futura'
        ELSE 'OK'
    END as quality_status
FROM global_orders;
```

-- Ver reporte de calidad
```
SELECT quality_status, COUNT(*) 
FROM data_quality_report 
GROUP BY quality_status;
```

### C.1: Vista Materializada para rendimiento

```
CREATE MATERIALIZED VIEW mv_sales_summary AS
SELECT 
    channel,
    source_system,
    COUNT(*) as total_orders,
    ROUND(SUM(amount), 2) as total_amount,
    ROUND(AVG(amount), 2) as avg_amount,
    MIN(order_date) as first_order,
    MAX(order_date) as last_order,
    NOW() as last_refresh
FROM global_orders
GROUP BY channel, source_system;
```

-- Crear índice
```
CREATE INDEX idx_mv_channel ON mv_sales_summary(channel);
```

-- Consultar (mucho más rápido)
```
SELECT * FROM mv_sales_summary;

-- Refrescar cuando haya nuevos datos
REFRESH MATERIALIZED VIEW mv_sales_summary;
```
---

## Seguridad Implementada

### Servidores y User Mappings

-- Ver servidores configurados
```
\des+
```

-- Ver mapeos de usuarios
```
\deu+
```

### Control de acceso (opcional)

-- Crear usuario de solo lectura
```
CREATE USER readonly_user WITH PASSWORD 'readonly123';
```

-- Otorgar permisos
```
GRANT USAGE ON SCHEMA public TO readonly_user;
GRANT SELECT ON global_orders TO readonly_user;
GRANT SELECT ON global_orders_v2 TO readonly_user;
GRANT SELECT ON global_web_orders TO readonly_user;
```
---

## Validación y Pruebas

### Correctitud: Comparar conteos

```
SELECT 'Total en global_orders' as origen, COUNT(*) as registros
FROM global_orders
UNION ALL
SELECT 'Solo PG', COUNT(*)
FROM orders_pg
UNION ALL
SELECT 'Solo MySQL simulado', COUNT(*)
FROM orders_mysql;
```

### Resiliencia: Probar falla de una fuente

Apagar pg_source2:
```
docker stop pg_source2
```

Intentar consultar (debe mostrar error):
```
SELECT source_system, COUNT(*) 
FROM global_orders 
GROUP BY source_system;
```

Reiniciar el contenedor:
```
docker start pg_source2
```

Esperar 5 segundos y volver a consultar (ahora debe funcionar):
```
SELECT source_system, COUNT(*) 
FROM global_orders 
GROUP BY source_system;
```
---

## Comandos Útiles

### Conectarse al federador

```
docker exec -it pg_federator psql -U feduser -d globaldb
```

### Conectarse a pg_source

```
docker exec -it pg_source psql -U srcuser -d ventas_pg
```

### Conectarse a pg_source2

```
docker exec -it pg_source2 psql -U srcuser2 -d ventas_mysql
```

### Ver tablas foráneas

```
\dE
```

### Ver servidores remotos

```
\des+
```

### Ver user mappings

```
\deu+
```

### Ver vistas

```
\dv
```

### Ver vistas materializadas

```
\dm
```

### Describir estructura de una tabla/vista

```
\d global_orders
```

### Detener todos los contenedores

```
docker compose down
```

### Detener y eliminar volúmenes (CUIDADO: borra datos)

```
docker compose down -v
```

### Ver logs de un contenedor

```
docker logs pg_federator
docker logs pg_source
docker logs pg_source2
```

### Reiniciar un contenedor

```
docker restart pg_federator
```
---

## Troubleshooting (Solución de Problemas)

### Los contenedores no inician

Ver logs:
```
docker compose logs pg_federator
docker compose logs pg_source
docker compose logs pg_source2
```

### No aparecen datos en global_orders

Verificar que las fuentes tengan datos:

```
docker exec -it pg_source psql -U srcuser -d ventas_pg -c "SELECT COUNT(*) FROM orders_pg;"
docker exec -it pg_source2 psql -U srcuser2 -d ventas_mysql -c "SELECT COUNT(*) FROM orders_mysql;"
```

### Error: "relation does not exist"

Asegúrate de haber ejecutado los pasos de configuración del federador (paso 6)

### Error: "server does not exist"

Ejecuta los comandos CREATE SERVER del paso 6

### Error de conexión entre contenedores

Verificar que estén en la misma red Docker:
```
docker network ls
docker network inspect sbdf-network
```

### El paginador no deja copiar el output

Desactivar paginador:
```
\pset pager off
```
---

## Decisiones de Diseño

### ¿Por qué 2 PostgreSQL en lugar de MySQL real?

Se utilizó un segundo servidor PostgreSQL (pg_source2) para simular la fuente MySQL debido a:

1. Incompatibilidad de mysql_fdw con la imagen de PostgreSQL/ParadeDB utilizada
2. Facilita el despliegue sin compilación manual de extensiones
3. No afecta los objetivos de aprendizaje sobre:
   - Federación de datos
   - Mapeos GAV
   - Consultas distribuidas
   - Pushdown de predicados
   - Arquitectura de SBDF

En el informe se documenta esta decisión como una adaptación práctica del laboratorio.

---