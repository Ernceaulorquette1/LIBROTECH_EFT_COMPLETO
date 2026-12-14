SELECT USER FROM DUAL;
SELECT table_name FROM user_tables;

--------Verificar los objetos instalados


SELECT object_name, object_type, status
FROM user_objects
WHERE object_type IN (
    'TABLE',
    'PROCEDURE',
    'FUNCTION',
    'PACKAGE',
    'PACKAGE BODY',
    'TRIGGER'
)
ORDER BY object_type, object_name;



SELECT name, type, line, position, text
FROM user_errors
ORDER BY name, sequence;



ALTER PROCEDURE LT_SP_REGISTRAR_VENTA COMPILE;


SELECT name, type, line, position, text
FROM user_errors
WHERE name = 'LT_SP_REGISTRAR_VENTA'
ORDER BY sequence;


SELECT sequence_name, last_number
FROM user_sequences
ORDER BY sequence_name;


SELECT line, text
FROM user_source
WHERE name = 'LT_SP_REGISTRAR_VENTA'
AND type = 'PROCEDURE'
ORDER BY line;


DECLARE
    v_inicio NUMBER;
    v_existe NUMBER;
BEGIN
    SELECT COUNT(*)
    INTO v_existe
    FROM user_sequences
    WHERE sequence_name = 'SEQ_PEDIDO';

    IF v_existe = 0 THEN
        SELECT NVL(MAX(id_pedido), 0) + 1
        INTO v_inicio
        FROM pedido;

        EXECUTE IMMEDIATE
            'CREATE SEQUENCE SEQ_PEDIDO START WITH '
            || v_inicio ||
            ' INCREMENT BY 1 NOCACHE NOCYCLE';
    END IF;

    SELECT COUNT(*)
    INTO v_existe
    FROM user_sequences
    WHERE sequence_name = 'SEQ_DETALLE';

    IF v_existe = 0 THEN
        SELECT NVL(MAX(id_detalle), 0) + 1
        INTO v_inicio
        FROM detalle_pedido;

        EXECUTE IMMEDIATE
            'CREATE SEQUENCE SEQ_DETALLE START WITH '
            || v_inicio ||
            ' INCREMENT BY 1 NOCACHE NOCYCLE';
    END IF;
END;
/


ALTER PROCEDURE LT_SP_REGISTRAR_VENTA COMPILE;

SELECT object_name, object_type, status
FROM user_objects
WHERE object_name = 'LT_SP_REGISTRAR_VENTA';



SELECT object_name, object_type, status
FROM user_objects
WHERE status = 'INVALID';


SELECT LT_FN_VENTAS_TOTALES() AS TOTAL_VENTAS
FROM DUAL;


SELECT USER FROM DUAL;

SELECT SYS_CONTEXT('USERENV', 'CON_NAME')
FROM DUAL;


SELECT USER FROM DUAL;

SELECT
    USER AS USUARIO,
    SYS_CONTEXT('USERENV', 'CON_NAME') AS SERVICIO
FROM DUAL;


---4. Verificar los datos en Oracle
Después de sincronizar, ejecuta estas consultas en SQL Developer.

Clientes:
SELECT * FROM LT_SYNC_CLIENTE;


Productos:
SELECT * FROM LT_SYNC_PRODUCTO;


Pedidos:
SELECT * FROM LT_SYNC_PEDIDO;


Detalles:
SELECT * FROM LT_SYNC_DETALLE;


Pagos:
SELECT * FROM LT_SYNC_PAGO;


Resumen general:
SELECT * FROM LT_SYNC_RESUMEN;

SELECT * FROM LT_SYNC_RESUMEN;



SELECT * FROM LT_SYNC_CONTROL;


Esta consulta permite comprobar el registro de control de la sincronización.
8. Código completo de verificación
También puedes copiar todo este bloque en una nueva hoja de trabajo y ejecutarlo con F5.
-- LIBROTECH EFT
-- Verificacion de sincronizacion MongoDB y Oracle

SELECT 'CLIENTES' AS ENTIDAD, COUNT(*) AS CANTIDAD
FROM LT_SYNC_CLIENTE

UNION ALL

SELECT 'PRODUCTOS', COUNT(*)
FROM LT_SYNC_PRODUCTO

UNION ALL

SELECT 'PEDIDOS', COUNT(*)
FROM LT_SYNC_PEDIDO

UNION ALL

SELECT 'DETALLES', COUNT(*)
FROM LT_SYNC_DETALLE

UNION ALL

SELECT 'PAGOS', COUNT(*)
FROM LT_SYNC_PAGO;

-- Resumen de sincronizacion
SELECT * FROM LT_SYNC_RESUMEN;

-- Control de sincronizacion
SELECT * FROM LT_SYNC_CONTROL;

----2. RECORD – Tipo de dato compuesto
---Permite almacenar diferentes tipos de datos dentro de una misma estructura.

SET SERVEROUTPUT ON;

DECLARE
    TYPE t_resumen IS RECORD (
        clientes NUMBER,
        productos NUMBER,
        pedidos NUMBER,
        ventas NUMBER
    );

    v_resumen t_resumen;

BEGIN
    SELECT clientes, productos, pedidos, ventas
    INTO v_resumen
    FROM LT_SYNC_RESUMEN;

    DBMS_OUTPUT.PUT_LINE('Clientes: ' || v_resumen.clientes);
    DBMS_OUTPUT.PUT_LINE('Productos: ' || v_resumen.productos);
    DBMS_OUTPUT.PUT_LINE('Pedidos: ' || v_resumen.pedidos);
    DBMS_OUTPUT.PUT_LINE('Ventas: $' || v_resumen.ventas);
END;
/


3. VARRAY – Arreglo de estados


SET SERVEROUTPUT ON;

DECLARE
    TYPE t_estados IS VARRAY(3) OF VARCHAR2(30);

    v_estados t_estados := t_estados(
        'PAGADO',
        'ENVIADO',
        'ENTREGADO'
    );

    v_cantidad NUMBER;

BEGIN
    FOR i IN 1..v_estados.COUNT LOOP

        SELECT COUNT(*)
        INTO v_cantidad
        FROM LT_SYNC_PEDIDO
        WHERE estado = v_estados(i);

        DBMS_OUTPUT.PUT_LINE(
            v_estados(i) || ': ' || v_cantidad
        );

    END LOOP;
END;



/

4. Cursor explícito sin parámetros
Permite recorrer todos los clientes sincronizados.


SET SERVEROUTPUT ON;

DECLARE
    CURSOR c_clientes IS
        SELECT id, nombre, email
        FROM LT_SYNC_CLIENTE;

BEGIN
    FOR r IN c_clientes LOOP

        DBMS_OUTPUT.PUT_LINE(
            'Cliente: ' || r.nombre ||
            ' | Email: ' || r.email
        );

    END LOOP;
END;
/


5. Cursor con parámetros y ciclos anidados


SET SERVEROUTPUT ON;

DECLARE
    CURSOR c_clientes IS
        SELECT id, nombre
        FROM LT_SYNC_CLIENTE;

    CURSOR c_pedidos(p_cliente VARCHAR2) IS
        SELECT id, estado, total
        FROM LT_SYNC_PEDIDO
        WHERE cliente_id = p_cliente;

BEGIN
    FOR c IN c_clientes LOOP

        DBMS_OUTPUT.PUT_LINE(
            'Cliente: ' || c.nombre
        );

        FOR p IN c_pedidos(c.id) LOOP

            DBMS_OUTPUT.PUT_LINE(
                'Pedido: ' || p.id ||
                ' | Estado: ' || p.estado ||
                ' | Total: $' || p.total
            );

        END LOOP;

    END LOOP;
END;
/

7. Procedimiento sin parámetros
Crear el procedimiento

CREATE OR REPLACE PROCEDURE LT_SYNC_SP_RESUMEN
IS
    v_clientes NUMBER;
    v_productos NUMBER;
    v_pedidos NUMBER;
    v_ventas NUMBER;

BEGIN
    SELECT clientes, productos, pedidos, ventas
    INTO v_clientes, v_productos, v_pedidos, v_ventas
    FROM LT_SYNC_RESUMEN;

    DBMS_OUTPUT.PUT_LINE('Clientes: ' || v_clientes);
    DBMS_OUTPUT.PUT_LINE('Productos: ' || v_productos);
    DBMS_OUTPUT.PUT_LINE('Pedidos: ' || v_pedidos);
    DBMS_OUTPUT.PUT_LINE('Ventas: $' || v_ventas);
END;
/


SET SERVEROUTPUT ON;

BEGIN
    LT_SYNC_SP_RESUMEN;
END;
/


8. Procedimiento con parámetros

CREATE OR REPLACE PROCEDURE LT_SYNC_SP_CLIENTE (
    p_id_cliente IN VARCHAR2
)
IS
    v_nombre VARCHAR2(400);
    v_total NUMBER;

BEGIN
    SELECT nombre
    INTO v_nombre
    FROM LT_SYNC_CLIENTE
    WHERE id = p_id_cliente;

    SELECT NVL(SUM(total), 0)
    INTO v_total
    FROM LT_SYNC_PEDIDO
    WHERE cliente_id = p_id_cliente
      AND estado IN ('PAGADO', 'ENVIADO', 'ENTREGADO');

    DBMS_OUTPUT.PUT_LINE('Cliente: ' || v_nombre);
    DBMS_OUTPUT.PUT_LINE('Compras: $' || v_total);

EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(
            -20001, 'Cliente inexistente'
        );
END;
/

SELECT id, nombre
FROM LT_SYNC_CLIENTE;

realizar una prueba automática con un cliente que tenga un pedido confirmado:

SET SERVEROUTPUT ON;

DECLARE
    v_id VARCHAR2(100);

BEGIN
    SELECT MIN(cliente_id)
    INTO v_id
    FROM LT_SYNC_PEDIDO
    WHERE estado IN ('PAGADO', 'ENVIADO', 'ENTREGADO');

    LT_SYNC_SP_CLIENTE(v_id);
END;
/

9. Función sin parámetros
Calcula las ventas totales de la base sincronizada.

CREATE OR REPLACE FUNCTION LT_SYNC_FN_VENTAS
RETURN NUMBER
IS
    v_total NUMBER;

BEGIN
    SELECT NVL(SUM(total), 0)
    INTO v_total
    FROM LT_SYNC_PEDIDO
    WHERE estado IN (
        'PAGADO',
        'ENVIADO',
        'ENTREGADO'
    );

    RETURN v_total;
END;
/


SELECT LT_SYNC_FN_VENTAS() AS TOTAL_VENTAS
FROM DUAL;