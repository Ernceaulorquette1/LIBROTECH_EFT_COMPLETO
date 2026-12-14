SET SERVEROUTPUT ON SIZE UNLIMITED;
DECLARE
 TYPE t_resumen IS RECORD(id_cliente cliente.id_cliente%TYPE, nombre VARCHAR2(120), total NUMBER);
 TYPE t_estados IS VARRAY(3) OF VARCHAR2(20);
 v_estados t_estados:=t_estados('PAGADO','ENVIADO','ENTREGADO');
 v_res t_resumen;
 CURSOR c_clientes IS SELECT id_cliente,nombre||' '||apellido nombre FROM cliente ORDER BY id_cliente;
 CURSOR c_pedidos(p_cliente NUMBER) IS SELECT p.id_pedido,p.estado,NVL(SUM(d.subtotal),0) total FROM pedido p LEFT JOIN detalle_pedido d ON d.id_pedido=p.id_pedido WHERE p.id_cliente=p_cliente GROUP BY p.id_pedido,p.estado;
BEGIN
 FOR c IN c_clientes LOOP
  v_res.id_cliente:=c.id_cliente; v_res.nombre:=c.nombre; v_res.total:=0;
  FOR p IN c_pedidos(c.id_cliente) LOOP
   FOR i IN 1..v_estados.COUNT LOOP
    IF p.estado=v_estados(i) THEN v_res.total:=v_res.total+p.total; EXIT; END IF;
   END LOOP;
  END LOOP;
  DBMS_OUTPUT.PUT_LINE(v_res.nombre||' | ventas confirmadas: '||v_res.total);
 END LOOP;
END;
/
-- Pruebas independientes de excepciones, sin modificar datos.
DECLARE v_stock NUMBER;
BEGIN
 SELECT stock INTO v_stock FROM producto WHERE id_producto=-999999;
EXCEPTION WHEN NO_DATA_FOUND THEN DBMS_OUTPUT.PUT_LINE('NO_DATA_FOUND: producto inexistente');
END;
/
DECLARE e_stock EXCEPTION; v_stock NUMBER; v_cantidad NUMBER;
BEGIN
 SELECT MIN(stock) INTO v_stock FROM producto;
 IF v_stock IS NULL THEN RAISE NO_DATA_FOUND; END IF;
 v_cantidad:=v_stock+1;
 IF v_cantidad>v_stock THEN RAISE e_stock; END IF;
EXCEPTION WHEN e_stock THEN DBMS_OUTPUT.PUT_LINE('Excepcion propia: stock insuficiente');
 WHEN NO_DATA_FOUND THEN DBMS_OUTPUT.PUT_LINE('No hay productos para probar');
END;
/
