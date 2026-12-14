// LIBROTECH BDY1103 EP3 — MongoDB Shell (mongosh)
// ADVERTENCIA: solo elimina los datos de la BD de demostracion LIBROTECH_EP3.
const dbLT = db.getSiblingDB('LIBROTECH_EP3');
['clientes','productos','pedidos','auditoria'].forEach(c => dbLT.getCollection(c).drop());

// Las categorias se embeben en producto; detalles y pago se embeben en pedido.
dbLT.createCollection('clientes', {validator: {$jsonSchema: {bsonType:'object',required:['nombre','email','activo'],properties:{nombre:{bsonType:'string'},email:{bsonType:'string'},activo:{bsonType:'bool'}}}}});
dbLT.createCollection('productos', {validator: {$jsonSchema: {bsonType:'object',required:['nombre','categoria','precio','stock'],properties:{nombre:{bsonType:'string'},precio:{bsonType:['int','long','double','decimal'],minimum:0},stock:{bsonType:['int','long'],minimum:0}}}}});
dbLT.createCollection('pedidos');
dbLT.createCollection('auditoria');
dbLT.clientes.createIndex({email:1},{unique:true});
dbLT.productos.createIndex({sku:1},{unique:true});
dbLT.pedidos.createIndex({clienteId:1,fecha: -1});

dbLT.clientes.insertMany([
 {_id:'CLI001',nombre:'Ana Rojas',email:'ana@ejemplo.cl',telefono:'912345678',activo:true},
 {_id:'CLI002',nombre:'Luis Perez',email:'luis@ejemplo.cl',telefono:'987654321',activo:true}
]);
dbLT.productos.insertMany([
 {_id:'PRO001',sku:'LIB-001',nombre:'Fundamentos de Bases de Datos',categoria:{id:'CAT001',nombre:'Informatica'},precio:29990,stock:12},
 {_id:'PRO002',sku:'LIB-002',nombre:'Programacion con Java',categoria:{id:'CAT001',nombre:'Informatica'},precio:34990,stock:8},
 {_id:'PRO003',sku:'LIB-003',nombre:'Diseno de Software',categoria:{id:'CAT002',nombre:'Ingenieria'},precio:25990,stock:4}
]);
print('BD LIBROTECH_EP3 creada: '+dbLT.clientes.countDocuments({})+' clientes y '+dbLT.productos.countDocuments({})+' productos');
