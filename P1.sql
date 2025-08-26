-- Creacion de roles para Postresql
CREATE ROLE p1bd2 WITH LOGIN SUPERUSER PASSWORD 'password';
CREATE ROLE p1bd2a WITH LOGIN SUPERUSER PASSWORD 'password';

-- Crear la base de datos
CREATE DATABASE "Practica1_BD2_201931804" OWNER postgres;

-- Cambiar a la db
\c Practica1_BD2_201931804

-- Insercion de la base de datos brindada
CREATE TABLE accounts (
    id SERIAL PRIMARY KEY,
    holder VARCHAR(80) NOT NULL,
    balance NUMERIC(12, 2) NOT NULL CHECK (balance >= 0)
);
INSERT INTO accounts (holder, balance)
VALUES ('Ana', 800.00),
    ('Ben', 450.00),
    ('Carla', 1_250.00);
CREATE TABLE products (
    id SERIAL PRIMARY KEY,
    name VARCHAR(60) NOT NULL,
    stock_qty INTEGER NOT NULL
);
INSERT INTO products (name, stock_qty)
VALUES ('Mouse', 30),
    ('Teclado', 25);
CREATE TABLE orders (
    id SERIAL PRIMARY KEY,
    product_id INT REFERENCES products(id),
    qty INT NOT NULL,
    created_at TIMESTAMP DEFAULT NOW()
);

-- Fase 1: 
SELECT * FROM accounts;
SELECT * FROM products;
SELECT * FROM orders;

-- Fase 2:
-- a. Atomicidad
SELECT * FROM accounts;
BEGIN;
UPDATE accounts SET balance = balance - 100 WHERE id = '1';
UPDATE accounts SET balance = balance + 100 WHERE id = '2';
SELECT 1/0;
ROLLBACK;
SELECT * FROM accounts;

-- b. Durabilidad
SELECT * FROM accounts;
BEGIN;
UPDATE accounts SET balance = balance - 100 WHERE id = '1';
UPDATE accounts SET balance = balance + 100 WHERE id = '2';
COMMIT;
SELECT * FROM accounts;
-- Matar el contenedor ( sudo docker restart pg-bd2-2001931804)
-- Comprobar la durabilidad
SELECT * FROM accounts;

-- Fase 3:
-- READ COMMITED Ambas Sesiones
BEGIN;
SET TRANSACTION ISOLATION LEVEL READ COMMITTED;

-- Sesion A
SELECT * balance FROM accounts WHERE id = 1;

-- Sesion B
UPDATE accounts SET balance = balance + 50 WHERE id = 1;
COMMIT;

-- Sesion A
SELECT * balance FROM accounts WHERE id = 1;
ROLLBACK;

-- REPEATABLE READ Ambas Sesiones
BEGIN;
SET TRANSACTION ISOLATION LEVEL REPEATABLE READ;

-- Sesion A
SELECT * balance FROM accounts WHERE id = 1;

-- Sesion B
UPDATE accounts SET balance = balance + 50 WHERE id = 1;
COMMIT;

-- Sesion A
SELECT * balance FROM accounts WHERE id = 1;
ROLLBACK;

-- SERIALIZABLE Ambas Sesiones
BEGIN;
SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;

-- Sesion A
SELECT * balance FROM accounts WHERE id = 1;

-- Sesion B
UPDATE accounts SET balance = balance + 50 WHERE id = 1;
COMMIT;

-- Sesion A
SELECT * balance FROM accounts WHERE id = 1;
ROLLBACK;
SELECT * balance FROM accounts WHERE id = 1;

-- Demostrando SERIALIZABLE agregando un UPDATE en Sesion A:
UPDATE accounts SET balance = balance + 50 WHERE id = 1;


-- Fase 4 Bloqueos Intencionales
-- Session A
BEGIN;
UPDATE products SET stock_qty = stock_qty - 1 WHERE id = 1;

-- Session B
BEGIN;
UPDATE products SET stock_qty = stock_qty - 1 WHERE id = 1;

-- Session C
SELECT pid, locktype, relation::regclass, mode, granted FROM pg_locks WHERE NOT granted;

-- Session A
COMMIT;


-- Fase 5: Deadlock controlado y resolucion

BEGIN;
UPDATE accounts SET balance = balance + 10 WHERE id = 1;

-- Session B 
BEGIN;
UPDATE accounts SET balance = balance + 20 WHERE id = 2;

-- Session A 
UPDATE accounts SET balance = balance + 10 WHERE id = 2;

-- Session B
UPDATE accounts SET balance = balance + 20 WHERE id = 1;

-- Culminar sesiones con
COMMIT;
ROLLBACK;

-- ver los tipos de actividad
\d+ pg_catalog.ps_stat_activity

-- COnsulta para ver los tipos de bloqueos que se dan
SELECT pid, usename, datname, state, wait_event_type, wait_event FROM pg_catalog.pg_stat_activity;

-- Fase 6: Procedimiento Transaccional seguro.

CREATE FUNCTION transfer(src_id INT, dst_id INT, amount NUMERIC)RETURNS VOID 
LANGUAGE plpgsql
AS $$
DECLARE
    a INT; -- src_id
    b INT; -- dst_id
    src_bal NUMERIC; -- saldo a mover
BEGIN

    --Validacion
    IF amount <= 0 THEN
        RAISE EXCEPTION 'amount needs to be > 0';
    END IF;

    SELECT balance INTO src_bal FROM accounts WHERE id = src_id;
    IF src_bal < amount THEN
        RAISE EXCEPTION 'the account hasn enough balance';
    END IF;

    -- Se fija el orden de las llamadas
    a := LEAST(src_id, dst_id); 
    b := GREATEST(src_id, dst_id); 
    
    -- Bloqueamos las filas 
    PERFORM 1 FROM accounts WHERE id = a FOR UPDATE;
    PERFORM 1 FROM accounts WHERE id = b FOR UPDATE;

    UPDATE accounts SET balance = balance - amount WHERE id = src_id;
    UPDATE accounts SET balance = balance + amount WHERE id = dst_id;

END;
$$;