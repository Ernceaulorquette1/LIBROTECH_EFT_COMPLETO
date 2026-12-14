const v=db.getSiblingDB('LIBROTECH_EP3');
print('=== COLECCIONES ===');printjson(v.getCollectionNames());
print('=== CLIENTES ===');printjson(v.clientes.find().toArray());
print('=== PRODUCTOS ===');printjson(v.productos.find().toArray());
print('=== PEDIDOS ===');printjson(v.pedidos.find().toArray());
print('=== AUDITORIA ===');printjson(v.auditoria.find().toArray());
print('=== INDICES ===');printjson(v.productos.getIndexes());
print('=== CONTEOS ===');printjson({clientes:v.clientes.countDocuments({}),productos:v.productos.countDocuments({}),pedidos:v.pedidos.countDocuments({}),auditoria:v.auditoria.countDocuments({})});
