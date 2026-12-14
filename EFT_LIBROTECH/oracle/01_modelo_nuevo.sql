-- SOLO esquema nuevo y vacio. Si ya tiene EP1, omitir este archivo.
CREATE TABLE categoria(id_categoria NUMBER PRIMARY KEY,nombre VARCHAR2(50) NOT NULL,descripcion VARCHAR2(200));
CREATE TABLE cliente(id_cliente NUMBER PRIMARY KEY,rut VARCHAR2(12) UNIQUE NOT NULL,nombre VARCHAR2(50) NOT NULL,apellido VARCHAR2(50) NOT NULL,email VARCHAR2(100) UNIQUE NOT NULL,telefono VARCHAR2(20),direccion VARCHAR2(150),fecha_registro DATE DEFAULT SYSDATE NOT NULL);
CREATE TABLE producto(id_producto NUMBER PRIMARY KEY,id_categoria NUMBER NOT NULL REFERENCES categoria,nombre VARCHAR2(100) NOT NULL,descripcion VARCHAR2(500),precio NUMBER(10,2) NOT NULL CHECK(precio>0),stock NUMBER NOT NULL CHECK(stock>=0),imagen_url VARCHAR2(200));
CREATE TABLE pedido(id_pedido NUMBER PRIMARY KEY,id_cliente NUMBER NOT NULL REFERENCES cliente,fecha_pedido DATE DEFAULT SYSDATE,estado VARCHAR2(20) DEFAULT 'PENDIENTE' NOT NULL CHECK(estado IN ('PENDIENTE','PAGADO','ENVIADO','ENTREGADO','CANCELADO')),total NUMBER(10,2) DEFAULT 0 NOT NULL CHECK(total>=0));
CREATE TABLE detalle_pedido(id_detalle NUMBER PRIMARY KEY,id_pedido NUMBER NOT NULL REFERENCES pedido,id_producto NUMBER NOT NULL REFERENCES producto,cantidad NUMBER NOT NULL CHECK(cantidad>0),precio_unitario NUMBER(10,2) NOT NULL CHECK(precio_unitario>0),subtotal NUMBER(10,2) NOT NULL CHECK(subtotal>=0));
CREATE TABLE pago(id_pago NUMBER PRIMARY KEY,id_pedido NUMBER NOT NULL REFERENCES pedido,fecha_pago DATE DEFAULT SYSDATE,metodo_pago VARCHAR2(30) NOT NULL CHECK(metodo_pago IN ('TARJETA','TRANSFERENCIA','WEBPAY','EFECTIVO')),monto NUMBER(10,2) NOT NULL CHECK(monto>0),estado VARCHAR2(20) DEFAULT 'PENDIENTE' NOT NULL CHECK(estado IN ('PENDIENTE','APROBADO','RECHAZADO')));
INSERT INTO categoria VALUES(1,'Informatica','Libros tecnicos');
INSERT INTO cliente(id_cliente,rut,nombre,apellido,email) VALUES(1,'11111111-1','Ana','Demo','ana@example.cl');
INSERT INTO producto(id_producto,id_categoria,nombre,precio,stock) VALUES(1,1,'Bases de Datos',29990,10);
INSERT INTO pedido(id_pedido,id_cliente,estado,total) VALUES(1,1,'PAGADO',59980);
INSERT INTO detalle_pedido VALUES(1,1,1,2,29990,59980);
INSERT INTO pago(id_pago,id_pedido,metodo_pago,monto,estado) VALUES(1,1,'WEBPAY',59980,'APROBADO');
COMMIT;
