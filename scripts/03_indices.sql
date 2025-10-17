-- ========================================
-- CREACIÓN DE ÍNDICES
-- Ejecutar en las fuentes (pg_source y pg_source2)
-- ========================================

-- Para pg_source:
-- docker exec -it pg_source psql -U srcuser -d ventas_pg -f /scripts/indices_pg.sql

CREATE INDEX IF NOT EXISTS idx_orders_pg_date ON orders_pg(order_date);
CREATE INDEX IF NOT EXISTS idx_orders_pg_channel ON orders_pg(channel);
CREATE INDEX IF NOT EXISTS idx_orders_pg_customer ON orders_pg(customer_id);

-- Para pg_source2:
-- docker exec -it pg_source2 psql -U srcuser2 -d ventas_mysql -f /scripts/indices_mysql.sql

CREATE INDEX IF NOT EXISTS idx_orders_mysql_date ON orders_mysql(order_date);
CREATE INDEX IF NOT EXISTS idx_orders_mysql_channel ON orders_mysql(channel);
CREATE INDEX IF NOT EXISTS idx_orders_mysql_customer ON orders_mysql(customer_id);