-- LIBROTECH EFT - BDY1103
-- PL/SQL sobre la replica MongoDB -> Oracle
-- Ejecutar en LIBROTECH_EFT con F5. Requiere 04_sincronizacion.sql.
-- No elimina ni modifica los objetos originales. Pruebas DML con rollback.
SET SERVEROUTPUT ON SIZE UNLIMITED

-- Resultados esperados: referencia de la ultima captura, no ejecucion real.
-- Ejecutar cada seccion completa con F5 (incluidas las barras /).

-- ====================================================================
-- 2. RECORD – Tipo de dato compuesto
-- Permite almacenar diferentes tipos de datos dentro de una misma estructura.
DECLARE
    TYPE t_resumen IS RECORD (clientes NUMBER, productos NUMBER, pedidos NUMBER, ventas NUMBER);
    v_resumen t_resumen;
BEGIN
    SELECT clientes, productos, pedidos, ventas INTO v_resumen FROM LT_SYNC_RESUMEN;
    DBMS_OUTPUT.PUT_LINE('Clientes: ' || v_resumen.clientes);
    DBMS_OUTPUT.PUT_LINE('Productos: ' || v_resumen.productos);
    DBMS_OUTPUT.PUT_LINE('Pedidos: ' || v_resumen.pedidos);
    DBMS_OUTPUT.PUT_LINE('Ventas: $' || v_resumen.ventas);
END;
/
-- RESULTADO ESPERADO:
-- Clientes: 6; Productos: 4; Pedidos: 5; Ventas: $460000.

-- ====================================================================
-- 3. VARRAY – Arreglo de estados
-- Coleccion ordenada de tamano maximo definido.
DECLARE
    TYPE t_estados IS VARRAY(3) OF VARCHAR2(30);
    v_estados t_estados := t_estados('PAGADO','ENVIADO','ENTREGADO');
    v_cantidad NUMBER;
BEGIN
    FOR i IN 1..v_estados.COUNT LOOP
        SELECT COUNT(*) INTO v_cantidad FROM LT_SYNC_PEDIDO WHERE estado = v_estados(i);
        DBMS_OUTPUT.PUT_LINE(v_estados(i) || ': ' || v_cantidad);
    END LOOP;
END;
/
-- RESULTADO ESPERADO:
-- Cantidad de pedidos por cada estado; valores exactos dependen de la replica.

-- ====================================================================
-- 4. Cursor explicito sin parametros
-- Recorre todos los clientes sincronizados.
DECLARE
    CURSOR c_clientes IS SELECT id, nombre, email FROM LT_SYNC_CLIENTE;
BEGIN
    FOR r IN c_clientes LOOP
        DBMS_OUTPUT.PUT_LINE('Cliente: ' || r.nombre || ' | Email: ' || r.email);
    END LOOP;
END;
/
-- RESULTADO ESPERADO:
-- Lista de los 6 clientes con sus correos.

-- ====================================================================
-- 5. Cursor con parametros y ciclos anidados
-- Consulta los pedidos correspondientes a cada cliente.
DECLARE
    CURSOR c_clientes IS SELECT id, nombre FROM LT_SYNC_CLIENTE;
    CURSOR c_pedidos(p_cliente VARCHAR2) IS
        SELECT id, estado, total FROM LT_SYNC_PEDIDO WHERE cliente_id = p_cliente;
BEGIN
    FOR c IN c_clientes LOOP
        DBMS_OUTPUT.PUT_LINE('Cliente: ' || c.nombre);
        FOR p IN c_pedidos(c.id) LOOP
            DBMS_OUTPUT.PUT_LINE('Pedido: ' || p.id || ' | Estado: ' || p.estado || ' | Total: $' || p.total);
        END LOOP;
    END LOOP;
END;
/
-- RESULTADO ESPERADO:
-- Lista de clientes y sus pedidos; 5 pedidos en la captura.

-- ====================================================================
-- 6. Manejo de excepciones
-- 6.1. Excepcion predefinida NO_DATA_FOUND.
DECLARE
    v_nombre LT_SYNC_CLIENTE.nombre%TYPE;
BEGIN
    SELECT nombre INTO v_nombre FROM LT_SYNC_CLIENTE WHERE id = 'CLIENTE-INEXISTENTE';
    DBMS_OUTPUT.PUT_LINE(v_nombre);
EXCEPTION WHEN NO_DATA_FOUND THEN
    DBMS_OUTPUT.PUT_LINE('Error: el cliente no existe.');
END;
/
-- 6.2. Excepcion definida por el usuario: stock insuficiente.
DECLARE
    e_stock_insuficiente EXCEPTION;
    v_stock NUMBER;
    v_cantidad NUMBER := 1000000;
BEGIN
    SELECT NVL(MAX(stock),0) INTO v_stock FROM LT_SYNC_PRODUCTO;
    IF v_cantidad > v_stock THEN RAISE e_stock_insuficiente; END IF;
EXCEPTION WHEN e_stock_insuficiente THEN
    DBMS_OUTPUT.PUT_LINE('Error: stock insuficiente.');
END;
/
-- RESULTADO ESPERADO:
-- Error: el cliente no existe. Error: stock insuficiente (si el stock maximo es inferior a 1000000).

-- ====================================================================
-- 7. Procedimiento sin parametros
-- Muestra el resumen general de la replica.
CREATE OR REPLACE PROCEDURE LT_SYNC_SP_RESUMEN IS
    v_clientes NUMBER; v_productos NUMBER; v_pedidos NUMBER; v_ventas NUMBER;
BEGIN
    SELECT clientes, productos, pedidos, ventas INTO v_clientes,v_productos,v_pedidos,v_ventas FROM LT_SYNC_RESUMEN;
    DBMS_OUTPUT.PUT_LINE('Clientes: ' || v_clientes);
    DBMS_OUTPUT.PUT_LINE('Productos: ' || v_productos);
    DBMS_OUTPUT.PUT_LINE('Pedidos: ' || v_pedidos);
    DBMS_OUTPUT.PUT_LINE('Ventas: $' || v_ventas);
END;
/
BEGIN LT_SYNC_SP_RESUMEN; END;
/
-- RESULTADO ESPERADO:
-- Clientes: 6; Productos: 4; Pedidos: 5; Ventas: $460000.

-- ====================================================================
-- 8. Procedimiento con parametros
-- Recibe el ID del cliente y muestra sus compras confirmadas.
CREATE OR REPLACE PROCEDURE LT_SYNC_SP_CLIENTE(p_id_cliente IN VARCHAR2) IS
    v_nombre LT_SYNC_CLIENTE.nombre%TYPE;
    v_total NUMBER;
BEGIN
    SELECT nombre INTO v_nombre FROM LT_SYNC_CLIENTE WHERE id = p_id_cliente;
    SELECT NVL(SUM(total),0) INTO v_total FROM LT_SYNC_PEDIDO
    WHERE cliente_id = p_id_cliente AND estado IN ('PAGADO','ENVIADO','ENTREGADO');
    DBMS_OUTPUT.PUT_LINE('Cliente: ' || v_nombre);
    DBMS_OUTPUT.PUT_LINE('Compras: $' || v_total);
EXCEPTION WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(-20001,'Cliente inexistente');
END;
/
SELECT id,nombre FROM LT_SYNC_CLIENTE;
DECLARE v_id LT_SYNC_CLIENTE.id%TYPE;
BEGIN
    SELECT MIN(id) INTO v_id FROM LT_SYNC_CLIENTE;
    IF v_id IS NOT NULL THEN LT_SYNC_SP_CLIENTE(v_id); END IF;
END;
/
-- RESULTADO ESPERADO:
-- Nombre y compras confirmadas del cliente seleccionado; importe variable.

-- ====================================================================
-- 9. Funcion sin parametros
-- Calcula el total de ventas confirmadas sincronizadas.
CREATE OR REPLACE FUNCTION LT_SYNC_FN_VENTAS RETURN NUMBER IS
    v_total NUMBER;
BEGIN
    SELECT NVL(SUM(total),0) INTO v_total FROM LT_SYNC_PEDIDO
    WHERE estado IN ('PAGADO','ENVIADO','ENTREGADO');
    RETURN v_total;
END;
/
SELECT LT_SYNC_FN_VENTAS() AS TOTAL_VENTAS FROM DUAL;
-- RESULTADO ESPERADO:
-- TOTAL_VENTAS = 460000, si los estados confirmados coinciden con el resumen.

-- ====================================================================
-- 10. Funcion con parametros
-- Calcula el total de un pedido a partir de sus detalles.
CREATE OR REPLACE FUNCTION LT_SYNC_FN_PEDIDO(p_id_pedido IN VARCHAR2) RETURN NUMBER IS
    v_total NUMBER;
BEGIN
    SELECT NVL(SUM(subtotal),0) INTO v_total FROM LT_SYNC_DETALLE WHERE pedido_id = p_id_pedido;
    RETURN v_total;
END;
/
SELECT id,estado,total,LT_SYNC_FN_PEDIDO(id) AS TOTAL_CALCULADO FROM LT_SYNC_PEDIDO;
-- RESULTADO ESPERADO:
-- 5 filas; TOTAL_CALCULADO debe coincidir con total si los detalles son consistentes.

-- ====================================================================
-- 11. PACKAGE con elementos publicos y privados
-- 11.1. Especificacion: interfaz publica.
CREATE OR REPLACE PACKAGE LT_SYNC_PKG_GESTION IS
    PROCEDURE mostrar_resumen;
    FUNCTION total_ventas RETURN NUMBER;
    FUNCTION total_pedido(p_id VARCHAR2) RETURN NUMBER;
END LT_SYNC_PKG_GESTION;
/
-- 11.2. Cuerpo: implementacion y validacion privada.
CREATE OR REPLACE PACKAGE BODY LT_SYNC_PKG_GESTION IS
    PROCEDURE validar_pedido(p_id VARCHAR2) IS
        v_existe NUMBER;
    BEGIN
        SELECT COUNT(*) INTO v_existe FROM LT_SYNC_PEDIDO WHERE id = p_id;
        IF v_existe = 0 THEN RAISE_APPLICATION_ERROR(-20002,'Pedido inexistente'); END IF;
    END validar_pedido;
    PROCEDURE mostrar_resumen IS
    BEGIN LT_SYNC_SP_RESUMEN; END mostrar_resumen;
    FUNCTION total_ventas RETURN NUMBER IS
    BEGIN RETURN LT_SYNC_FN_VENTAS(); END total_ventas;
    FUNCTION total_pedido(p_id VARCHAR2) RETURN NUMBER IS
    BEGIN
        validar_pedido(p_id);
        RETURN LT_SYNC_FN_PEDIDO(p_id);
    END total_pedido;
END LT_SYNC_PKG_GESTION;
/
-- 11.3. Pruebas del package.
BEGIN LT_SYNC_PKG_GESTION.mostrar_resumen; END;
/
SELECT LT_SYNC_PKG_GESTION.total_ventas() AS TOTAL_PACKAGE FROM DUAL;
SELECT id,LT_SYNC_PKG_GESTION.total_pedido(id) AS TOTAL_PEDIDO FROM LT_SYNC_PEDIDO;
-- RESULTADO ESPERADO:
-- Resumen general; TOTAL_PACKAGE = 460000 bajo la misma condicion de la funcion; totales por pedido.

-- ====================================================================
-- 12. TRIGGERS – Disparadores
-- 12.1. ROW LEVEL: valida el stock de cada producto.
CREATE OR REPLACE TRIGGER LT_SYNC_TRG_STOCK
BEFORE INSERT OR UPDATE OF stock ON LT_SYNC_PRODUCTO
FOR EACH ROW
BEGIN
    IF :NEW.stock IS NULL OR :NEW.stock < 0 THEN
        RAISE_APPLICATION_ERROR(-20003,'El stock debe ser mayor o igual a cero');
    END IF;
END;
/
-- Prueba controlada: captura el error esperado y revierte cualquier cambio.
DECLARE
    e_stock EXCEPTION;
    PRAGMA EXCEPTION_INIT(e_stock,-20003);
BEGIN
    SAVEPOINT prueba_stock;
    BEGIN
        UPDATE LT_SYNC_PRODUCTO SET stock = -10 WHERE id = (SELECT MIN(id) FROM LT_SYNC_PRODUCTO);
        DBMS_OUTPUT.PUT_LINE('Filas afectadas sin rechazo: ' || SQL%ROWCOUNT);
    EXCEPTION WHEN e_stock THEN DBMS_OUTPUT.PUT_LINE(SQLERRM); END;
    ROLLBACK TO prueba_stock;
END;
/
-- 12.2. Tabla de auditoria independiente (creacion reutilizable).
BEGIN
    EXECUTE IMMEDIATE 'CREATE TABLE LT_SYNC_AUDITORIA (id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY, operacion VARCHAR2(30), tabla VARCHAR2(50), usuario VARCHAR2(100), fecha TIMESTAMP DEFAULT SYSTIMESTAMP)';
EXCEPTION WHEN OTHERS THEN
    IF SQLCODE != -955 THEN RAISE; END IF;
END;
/
-- 12.3. STATEMENT LEVEL: registra una auditoria por sentencia UPDATE.
CREATE OR REPLACE TRIGGER LT_SYNC_TRG_PEDIDOS
AFTER UPDATE ON LT_SYNC_PEDIDO
BEGIN
    INSERT INTO LT_SYNC_AUDITORIA(operacion,tabla,usuario) VALUES ('UPDATE','LT_SYNC_PEDIDO',USER);
END;
/
-- Prueba de auditoria sin cambios permanentes.
SAVEPOINT prueba_trigger;
UPDATE LT_SYNC_PEDIDO SET estado = estado;
SELECT * FROM LT_SYNC_AUDITORIA;
ROLLBACK TO prueba_trigger;
-- RESULTADO ESPERADO:
-- ORA-20003 para stock negativo; una fila de auditoria adicional por UPDATE; pruebas revertidas.

-- ====================================================================
-- 13. Verificacion final de objetos PL/SQL
-- Todos los objetos deben estar VALID; USER_ERRORS debe estar vacio.
SELECT object_name,object_type,status FROM user_objects WHERE object_name LIKE 'LT_SYNC_%' ORDER BY object_type,object_name;
SELECT name,type,line,position,text FROM user_errors WHERE name LIKE 'LT_SYNC_%' ORDER BY name,sequence;
-- RESULTADO ESPERADO:
-- Objetos VALID y ninguna fila en USER_ERRORS, si compilan correctamente.

-- ====================================================================
-- 14. Consulta final para la presentacion
-- Compara la vista, la funcion y el package con los datos actuales.
SELECT clientes,productos,pedidos,pagos,ventas,
       LT_SYNC_FN_VENTAS() AS TOTAL_FUNCION,
       LT_SYNC_PKG_GESTION.total_ventas() AS TOTAL_PACKAGE,ultima_sync
FROM LT_SYNC_RESUMEN;
-- Referencia de la captura: 6 clientes, 4 productos, 5 pedidos, 3 pagos,
-- ventas 460000. Los valores cambian con cada sincronizacion.
-- RESULTADO ESPERADO:
-- 6 clientes, 4 productos, 5 pedidos, 3 pagos; ventas 460000; funcion y package deben coincidir si usan el mismo criterio.

-- ====================================================================
-- 15. Defensa: Node.js/Express replica MongoDB hacia tablas Oracle.
-- RESULTADO ESPERADO:
-- Replica unidireccional MongoDB hacia Oracle.

-- ====================================================================
-- 16. Ventajas: modularidad, reutilizacion y validacion; limites: desfase
-- entre sincronizaciones y costo de procesamiento. La replica es unidireccional.
-- FIN DEL SCRIPT
-- RESULTADO ESPERADO:
-- Modularidad y validacion; posible desfase entre sincronizaciones.

