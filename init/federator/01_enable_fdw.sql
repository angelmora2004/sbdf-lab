-- Habilitar postgres_fdw en el federador
CREATE EXTENSION IF NOT EXISTS postgres_fdw;
-- mysql_fdw probablemente no esté disponible por defecto; intentaremos crear extensión si existe
CREATE EXTENSION IF NOT EXISTS mysql_fdw;
