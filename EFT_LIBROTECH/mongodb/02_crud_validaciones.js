// Ejecutar DESPUES de 01_setup_seed.js, en mongosh.
const lt = db.getSiblingDB('LIBROTECH_EP3');
function imprimir(titulo, datos){print('\n=== '+titulo+' ==='); printjson(datos);}
function registrarAuditoria(operacion,coleccion,detalle){lt.auditoria.insertOne({operacion,coleccion,detalle,fecha:new Date()});}

// PREGUNTA 1: CREATE — nuevo cliente, con validaciones y manejo de excepciones
function crearCliente(c){
 try{
  if(!c || !c._id || !c.nombre?.trim() || !/^\S+@\S+\.\S+$/.test(c.email||'')) throw Error('ID, nombre y email valido son obligatorios');
  if(lt.clientes.findOne({_id:c._id}) || lt.clientes.findOne({email:c.email})) throw Error('Cliente o correo ya existe');
  lt.clientes.insertOne({...c,activo:true}); registrarAuditoria('CREATE','clientes',c._id);
  imprimir('CLIENTE REGISTRADO',lt.clientes.findOne({_id:c._id}));
 }catch(e){print('ERROR CREATE CLIENTE: '+e.message);}
}
crearCliente({_id:'CLI003',nombre:'Maria Soto',email:'maria@ejemplo.cl'});

// PREGUNTA 2: READ — busqueda de productos y reporte por categoria
imprimir('PRODUCTOS CON STOCK',lt.productos.find({stock:{$gt:0}},{_id:1,nombre:1,precio:1,stock:1}).sort({nombre:1}).toArray());
imprimir('PRODUCTOS POR CATEGORIA',lt.productos.aggregate([
 {$group:{_id:'$categoria.nombre',cantidad:{$sum:1},valorInventario:{$sum:{$multiply:['$precio','$stock']}}}},
 {$sort:{_id:1}}
]).toArray());

// PREGUNTA 3: UPDATE — modificar precio con validaciones y auditoria
function actualizarPrecio(id,nuevoPrecio){
 try{
  if(!Number.isFinite(nuevoPrecio)||nuevoPrecio<=0) throw Error('El precio debe ser mayor que cero');
  const anterior=lt.productos.findOne({_id:id}); if(!anterior) throw Error('Producto inexistente');
  lt.productos.updateOne({_id:id},{$set:{precio:nuevoPrecio}});
  registrarAuditoria('UPDATE','productos',`${id}: $${anterior.precio} -> $${nuevoPrecio}`);
  imprimir('PRECIO ACTUALIZADO',lt.productos.findOne({_id:id}));
 }catch(e){print('ERROR UPDATE: '+e.message);}
}
actualizarPrecio('PRO003',27990);

// PREGUNTA 4: DELETE — baja logica de cliente para conservar historial
function desactivarCliente(id){
 try{
  const c=lt.clientes.findOne({_id:id}); if(!c) throw Error('Cliente inexistente');
  if(!c.activo) throw Error('Cliente ya esta inactivo');
  lt.clientes.updateOne({_id:id},{$set:{activo:false}});
  registrarAuditoria('DELETE_LOGICO','clientes',id);
  imprimir('CLIENTE DESACTIVADO',lt.clientes.findOne({_id:id}));
 }catch(e){print('ERROR DELETE: '+e.message);}
}
desactivarCliente('CLI003');

// PREGUNTA 5: REGISTRO DE PEDIDO — valida cliente, producto y stock.
// En una sola actualizacion atomica del producto, el stock no queda negativo.
// ATENCION: sin transaccion, un fallo posterior puede dejar stock reservado.
// Para produccion usar transacciones MongoDB en replica set y operaciones idempotentes.
function crearPedido(idPedido,idCliente,idProducto,cantidad){
 let reservado=false, producto;
 try{
  if(!Number.isInteger(cantidad)||cantidad<=0) throw Error('Cantidad debe ser entero positivo');
  if(lt.pedidos.findOne({_id:idPedido})) throw Error('Pedido duplicado');
  const cliente=lt.clientes.findOne({_id:idCliente,activo:true}); if(!cliente) throw Error('Cliente inexistente o inactivo');
  producto=lt.productos.findOne({_id:idProducto}); if(!producto) throw Error('Producto inexistente');
  const cambio=lt.productos.updateOne({_id:idProducto,stock:{$gte:cantidad}},{$inc:{stock:-cantidad}});
  if(cambio.modifiedCount!==1) throw Error('Stock insuficiente');
  reservado=true;
  const total=producto.precio*cantidad;
  lt.pedidos.insertOne({_id:idPedido,clienteId:idCliente,clienteNombre:cliente.nombre,fecha:new Date(),estado:'PENDIENTE',
    detalles:[{productoId:idProducto,nombre:producto.nombre,cantidad,precioUnitario:producto.precio,subtotal:total}],
    total,pago:{metodo:null,estado:'PENDIENTE',monto:0}});
  reservado=false;
  registrarAuditoria('CREATE','pedidos',idPedido);
  imprimir('PEDIDO CREADO',lt.pedidos.findOne({_id:idPedido}));
 }catch(e){
  if(reservado){try{lt.productos.updateOne({_id:idProducto},{$inc:{stock:cantidad}});}catch(re){print('ALERTA: revisar reserva de stock: '+re.message);}}
  print('ERROR CREAR PEDIDO: '+e.message);
 }
}
crearPedido('PED001','CLI001','PRO001',2);
crearPedido('PED002','CLI002','PRO003',999); // prueba negativa

// PREGUNTA 6: UPDATE pedido / pago — cambio de estado y consulta de ventas
function confirmarPago(idPedido,metodo){
 try{
  if(!['TARJETA','TRANSFERENCIA','WEBPAY','EFECTIVO'].includes(metodo)) throw Error('Metodo de pago no valido');
  const p=lt.pedidos.findOne({_id:idPedido}); if(!p) throw Error('Pedido inexistente');
  if(p.estado!=='PENDIENTE') throw Error('Solo se pueden pagar pedidos pendientes');
  lt.pedidos.updateOne({_id:idPedido,estado:'PENDIENTE'},{$set:{estado:'PAGADO',pago:{metodo,estado:'APROBADO',monto:p.total,fecha:new Date()}}});
  registrarAuditoria('UPDATE','pedidos',`${idPedido} PAGADO`);
  imprimir('PAGO CONFIRMADO',lt.pedidos.findOne({_id:idPedido}));
 }catch(e){print('ERROR PAGO: '+e.message);}
}
confirmarPago('PED001','WEBPAY');
imprimir('RESUMEN VENTAS',lt.pedidos.aggregate([
 {$match:{estado:{$in:['PAGADO','ENVIADO','ENTREGADO']}}},
 {$group:{_id:null,cantidadPedidos:{$sum:1},ventasTotales:{$sum:'$total'}}}
]).toArray());
imprimir('AUDITORIA',lt.auditoria.find().sort({fecha:-1}).toArray());
