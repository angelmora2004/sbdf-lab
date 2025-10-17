-- ========================================
-- CONFIGURACIÓN DEL FEDERADOR
-- Laboratorio SBDF
-- ========================================

-- Conexión a PostgreSQL remoto
CREATE SERVER pg_remote_srv
  FOREIGN DATA WRAPPER postgres_fdw
  OPTIONS (host 'pg_source', dbname 'ventas_pg', port '5432');

CREATE USER MAPPING FOR feduser
  SERVER pg_remote_srv
  OPTIONS (user 'srcuser', password 'srcpass');

IMPORT FOREIGN SCHEMA public
  LIMIT TO (orders_pg)
  FROM SERVER pg_remote_srv INTO public;

-- Conexión a PostgreSQL 2 (MySQL simulado)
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

-- Verificación
SELECT 'Total orders' as check_name, COUNT(*) as value FROM global_orders;