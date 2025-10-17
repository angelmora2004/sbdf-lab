-- ========================================
-- EJERCICIOS ADICIONALES
-- Secciones A, B, C del laboratorio
-- ========================================

-- A.2: Vista de órdenes web
CREATE OR REPLACE VIEW global_web_orders AS
SELECT 
    order_date,
    SUM(amount) as daily_total,
    COUNT(*) as daily_orders
FROM global_orders
WHERE channel = 'web'
GROUP BY order_date
ORDER BY order_date;

-- A.3: Vista con currency armonizada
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

-- B.2: Control de calidad de datos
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

-- C.1: Materialized View
CREATE MATERIALIZED VIEW IF NOT EXISTS mv_sales_summary AS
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

CREATE INDEX IF NOT EXISTS idx_mv_channel ON mv_sales_summary(channel);

-- Consultas de verificación
SELECT * FROM global_web_orders;
SELECT * FROM global_orders_v2 LIMIT 10;
SELECT quality_status, COUNT(*) FROM data_quality_report GROUP BY quality_status;
SELECT * FROM mv_sales_summary;