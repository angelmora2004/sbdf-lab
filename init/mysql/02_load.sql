-- Usamos LOAD DATA INFILE; si falla, usar LOAD DATA LOCAL INFILE o importar manualmente
LOAD DATA INFILE '/docker-entrypoint-initdb.d/orders_mysql.csv'
INTO TABLE orders_mysql
FIELDS TERMINATED BY ','
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(order_id, customer_id, channel, amount, order_date);
