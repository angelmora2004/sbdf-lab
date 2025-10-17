-- ========================================
-- CONSULTAS DE PRUEBA
-- Sección 8.5 del laboratorio
-- ========================================

-- 1) Top ventas por canal
SELECT channel, ROUND(SUM(amount),2) AS total_amount, COUNT(*) AS n_orders
FROM global_orders
GROUP BY channel
ORDER BY total_amount DESC;

-- 2) Ventas por fecha con filtro (pushdown esperado)
SELECT order_date, SUM(amount) AS total
FROM global_orders
WHERE order_date BETWEEN DATE '2025-09-01' AND DATE '2025-09-05'
GROUP BY order_date
ORDER BY order_date;

-- 3) Muestra origen de datos
SELECT source_system, COUNT(*) as total_orders, ROUND(SUM(amount),2) as total_amount
FROM global_orders 
GROUP BY source_system;

-- 4) Clientes con gasto > 100
SELECT customer_id, ROUND(SUM(amount),2) AS spent
FROM global_orders
GROUP BY customer_id
HAVING SUM(amount) > 100
ORDER BY spent DESC;

-- Validación completa
SELECT * FROM global_orders ORDER BY order_date, order_id;