-- ========================================
-- ANÁLISIS DE RENDIMIENTO
-- Sección 8.6 del laboratorio
-- ========================================

-- Desactivar paginador para ver output completo
\pset pager off
\timing on

-- Análisis CON EXPLAIN ANALYZE
EXPLAIN (ANALYZE, VERBOSE, BUFFERS)
SELECT order_date, SUM(amount) AS total
FROM global_orders
WHERE order_date BETWEEN DATE '2025-09-01' AND DATE '2025-09-05'
GROUP BY order_date
ORDER BY order_date;

-- Consulta compleja para ver pushdown
EXPLAIN (ANALYZE, VERBOSE)
SELECT 
    channel,
    source_system,
    COUNT(*) as orders,
    ROUND(SUM(amount), 2) as total
FROM global_orders
WHERE order_date >= '2025-09-01'
  AND channel = 'web'
GROUP BY channel, source_system;

\timing off