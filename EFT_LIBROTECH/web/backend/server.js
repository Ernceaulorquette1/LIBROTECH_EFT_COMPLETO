require('dotenv').config();
const express=require('express');
const {MongoClient}=require('mongodb');
const {randomUUID}=require('crypto');
const path=require('path');
const app=express(); app.use(express.json());
const client=new MongoClient(process.env.MONGO_URI||'mongodb://127.0.0.1:27017');
let db;
const col=n=>db.collection(n), fail=m=>{throw new Error(m)}, text=v=>typeof v==='string'?v.trim():'', id=p=>p+'-'+randomUUID();
const route=(method,url,fn)=>app[method](url,async(req,res)=>{try{res.json(await fn(req))}catch(e){res.status(400).json({error:e.message})}});
const audit=(operacion,coleccion,documentoId,detalle)=>col('auditoria').insertOne({operacion,coleccion,documentoId,detalle,fecha:new Date()});
route('get','/api/status',async()=>{await db.command({ping:1});return {conectado:true,base:db.databaseName,mensaje:'MongoDB conectado correctamente'}});
for(const n of ['clientes','productos','pedidos','auditoria'])route('get','/api/'+n,()=>col(n).find().toArray());
route('get','/api/resumen',async()=>({clientes:await col('clientes').countDocuments(),productos:await col('productos').countDocuments(),pedidos:await col('pedidos').countDocuments(),ventas:(await col('pedidos').aggregate([{$match:{estado:{$in:['PAGADO','ENVIADO','ENTREGADO']}}},{$group:{_id:null,total:{$sum:'$total'}}}]).toArray())[0]?.total||0}));
route('post','/api/clientes',async({body:b})=>{const nombre=text(b.nombre),email=text(b.email).toLowerCase();if(!nombre||!/^\S+@\S+\.\S+$/.test(email))fail('Nombre y correo válido obligatorios');if(await col('clientes').findOne({email}))fail('Correo duplicado');const c={_id:id('CLI'),nombre,email,telefono:text(b.telefono),activo:true};await col('clientes').insertOne(c);await audit('CREATE','clientes',c._id,'Cliente creado');return c});
route('patch','/api/clientes/:id',async({params:p,body:b})=>{
 const c=await col('clientes').findOne({_id:p.id}); if(!c)fail('Cliente inexistente');
 const nombre=text(b.nombre??c.nombre),email=text(b.email??c.email).toLowerCase(),telefono=text(b.telefono??c.telefono),activo=b.activo??c.activo;
 if(!nombre||!/^\S+@\S+\.\S+$/.test(email))fail('Nombre y correo válido obligatorios');
 if(typeof activo!=='boolean')fail('Estado inválido');
 if(await col('clientes').findOne({email,_id:{$ne:p.id}}))fail('Correo duplicado');
 await col('clientes').updateOne({_id:p.id},{$set:{nombre,email,telefono,activo}});
 await audit('UPDATE','clientes',p.id,'Datos del cliente actualizados');return {ok:true};
});
route('delete','/api/clientes/:id',async({params:p})=>{if(!(await col('clientes').updateOne({_id:p.id,activo:true},{$set:{activo:false}})).matchedCount)fail('Cliente inexistente o inactivo');await audit('DELETE_LOGICO','clientes',p.id,'Baja lógica');return {ok:true}});
route('post','/api/productos',async({body:b})=>{const nombre=text(b.nombre),sku=text(b.sku),categoria=text(b.categoria),precio=Number(b.precio),stock=Number(b.stock);if(!nombre||!sku||!categoria||!Number.isSafeInteger(precio)||precio<=0||!Number.isSafeInteger(stock)||stock<0)fail('Datos de producto inválidos');if(await col('productos').findOne({sku}))fail('SKU duplicado');const p={_id:id('PRO'),nombre,sku,categoria:{id:categoria,nombre:categoria},precio,stock};await col('productos').insertOne(p);await audit('CREATE','productos',p._id,'Producto creado');return p});
route('patch','/api/productos/:id',async({params:p,body:b})=>{
 const old=await col('productos').findOne({_id:p.id});if(!old)fail('Producto inexistente');
 const nombre=text(b.nombre??old.nombre),sku=text(b.sku??old.sku),cat=text(b.categoria??old.categoria.nombre),precio=Number(b.precio??old.precio),stock=Number(b.stock??old.stock);
 if(!nombre||!sku||!cat||!Number.isSafeInteger(precio)||precio<=0||!Number.isSafeInteger(stock)||stock<0||b.precio===''||b.stock==='')fail('Datos de producto inválidos');
 if(await col('productos').findOne({sku,_id:{$ne:p.id}}))fail('SKU duplicado');
 const categoria=cat===old.categoria.nombre?old.categoria:{id:cat,nombre:cat};
 await col('productos').updateOne({_id:p.id},{$set:{nombre,sku,categoria,precio,stock}});
 await audit('UPDATE','productos',p.id,'Datos del producto actualizados');return {ok:true};
});
route('delete','/api/productos/:id',async({params:p})=>{if(await col('pedidos').findOne({'detalles.productoId':p.id}))fail('Producto asociado a pedidos');if(!(await col('productos').deleteOne({_id:p.id})).deletedCount)fail('Producto inexistente');await audit('DELETE','productos',p.id,'Producto eliminado');return {ok:true}});
route('post','/api/pedidos',async({body:b})=>{const q=Number(b.cantidad);if(!Number.isSafeInteger(q)||q<=0)fail('Cantidad inválida');const c=await col('clientes').findOne({_id:text(b.clienteId),activo:true});if(!c)fail('Cliente inexistente o inactivo');const pid=text(b.productoId);const p=await col('productos').findOneAndUpdate({_id:pid,stock:{$gte:q}},{$inc:{stock:-q}},{returnDocument:'before'});if(!p)fail('Producto inexistente o stock insuficiente');const total=p.precio*q,o={_id:id('PED'),clienteId:c._id,clienteNombre:c.nombre,fecha:new Date(),estado:'PENDIENTE',detalles:[{productoId:pid,nombre:p.nombre,cantidad:q,precioUnitario:p.precio,subtotal:total}],total,pago:{metodo:null,estado:'PENDIENTE',monto:0,fecha:null}};try{await col('pedidos').insertOne(o)}catch(e){await col('productos').updateOne({_id:pid},{$inc:{stock:q}});throw e}await audit('CREATE','pedidos',o._id,'Pedido registrado');return o});
// Modificación de pedidos pendientes de un solo producto.
route('patch','/api/pedidos/:id',async({params,body:b})=>{
 const q=Number(b.cantidad), pid=text(b.productoId);
 if(!Number.isSafeInteger(q)||q<=0)fail('Cantidad inválida');
 const c=await col('clientes').findOne({_id:text(b.clienteId),activo:true});if(!c)fail('Cliente inexistente o inactivo');
 const o=await col('pedidos').findOne({_id:params.id,estado:'PENDIENTE'});
 if(!o||o.detalles.length!==1)fail('Solo se pueden modificar pedidos pendientes de un producto');
 const d=o.detalles[0], same=d.productoId===pid;
 const p=await col('productos').findOne({_id:pid});if(!p)fail('Producto inexistente');
 const precio=same?d.precioUnitario:p.precio,total=precio*q;
 if(!Number.isSafeInteger(total)||total<=0)fail('Total inválido');
 // Reservar solo el incremento si se conserva el producto.
 const reserve=same?Math.max(0,q-d.cantidad):q;
 const release=same?Math.max(0,d.cantidad-q):d.cantidad;
 if(reserve && !(await col('productos').updateOne({_id:pid,stock:{$gte:reserve}},{$inc:{stock:-reserve}})).matchedCount)fail('Stock insuficiente');
 try {
  const r=await col('pedidos').updateOne({_id:o._id,estado:'PENDIENTE',detalles:o.detalles,clienteId:o.clienteId,total:o.total},{$set:{clienteId:c._id,clienteNombre:c.nombre,detalles:[{productoId:pid,nombre:p.nombre,cantidad:q,precioUnitario:precio,subtotal:total}],total}});
  if(!r.matchedCount)fail('El pedido cambió; actualice los datos');
 }catch(e){if(reserve)await col('productos').updateOne({_id:pid},{$inc:{stock:reserve}});throw e}
 if(release)await col('productos').updateOne({_id:d.productoId},{$inc:{stock:release}});
 await audit('UPDATE','pedidos',o._id,'Pedido modificado y stock ajustado');return {ok:true};
});
route('patch','/api/pedidos/:id/pago',async({params:p})=>{const o=await col('pedidos').findOne({_id:p.id,estado:'PENDIENTE'});if(!o)fail('Pedido inexistente o no pendiente');if(!(await col('pedidos').updateOne({_id:p.id,estado:'PENDIENTE',total:o.total,detalles:o.detalles,clienteId:o.clienteId},{$set:{estado:'PAGADO',pago:{metodo:'WEBPAY',estado:'APROBADO',monto:o.total,fecha:new Date()}}})).matchedCount)fail('Pedido ya procesado');await audit('UPDATE','pedidos',p.id,'Confirmación manual WEBPAY');return {ok:true}});
// EFT: consulta real de objetos PL/SQL, sin replicar ni mezclar datos.
app.get('/api/oracle/resumen',async(req,res)=>{
 let conn;
 try {
  if(!process.env.ORACLE_USER||!process.env.ORACLE_PASSWORD) return res.status(503).json({error:'Configure Oracle en .env'});
  const oracle=require('oracledb');
  conn=await oracle.getConnection({user:process.env.ORACLE_USER,password:process.env.ORACLE_PASSWORD,connectString:process.env.ORACLE_CONNECT_STRING});
  await conn.execute('BEGIN LT_PKG_GESTION.actualizar_todos; END;',[],{autoCommit:true});
  const r=await conn.execute('SELECT LT_FN_VENTAS_TOTALES() AS VENTAS, LT_PKG_GESTION.total_confirmado() AS TOTAL_PACKAGE, (SELECT COUNT(*) FROM LT_RESUMEN_CLIENTE) AS CLIENTES FROM dual',[],{outFormat:oracle.OUT_FORMAT_OBJECT});
  res.json(r.rows[0]);
 } catch(e){res.status(503).json({error:'Oracle no disponible o objetos sin compilar'});}
 finally{if(conn) await conn.close().catch(()=>{});}
});
// Replica relacional de MongoDB. No modifica las tablas EP1/EP2.
let syncRunning=false;
async function oracleConnection(){return require('oracledb').getConnection({user:process.env.ORACLE_USER,password:process.env.ORACLE_PASSWORD,connectString:process.env.ORACLE_CONNECT_STRING});}
async function syncSummary(conn){return (await conn.execute('SELECT * FROM LT_SYNC_RESUMEN',[],{outFormat:require('oracledb').OUT_FORMAT_OBJECT})).rows[0];}
route('get','/api/oracle/sync',async()=>{let conn;try{conn=await oracleConnection();return await syncSummary(conn)}finally{if(conn)await conn.close()}});
route('post','/api/oracle/sync',async()=>{
 if(syncRunning)fail('Sincronización en curso');syncRunning=true;let conn;
 try{
  const [cs,ps,os]=await Promise.all(['clientes','productos','pedidos'].map(n=>col(n).find().toArray()));
  const date=v=>v?new Date(v):null;
  conn=await oracleConnection();
  await conn.execute('LOCK TABLE LT_SYNC_CONTROL IN EXCLUSIVE MODE NOWAIT');
  for(const t of ['PAGO','DETALLE','PEDIDO','PRODUCTO','CLIENTE'])await conn.execute('DELETE FROM LT_SYNC_'+t);
  for(const c of cs)await conn.execute('INSERT INTO LT_SYNC_CLIENTE VALUES (:1,:2,:3,:4,:5)',[String(c._id),c.nombre,c.email||null,c.telefono||null,c.activo===false?0:1]);
  for(const p of ps)await conn.execute('INSERT INTO LT_SYNC_PRODUCTO VALUES (:1,:2,:3,:4,:5,:6)',[String(p._id),p.nombre,p.sku||null,p.categoria?.nombre||null,p.precio,p.stock]);
  for(const o of os){
   await conn.execute('INSERT INTO LT_SYNC_PEDIDO VALUES (:1,:2,:3,:4,:5)',[String(o._id),String(o.clienteId),date(o.fecha),o.estado,o.total]);
   for(const [i,d] of o.detalles.entries())await conn.execute('INSERT INTO LT_SYNC_DETALLE VALUES (:1,:2,:3,:4,:5,:6,:7)',[String(o._id),i+1,String(d.productoId),d.nombre,d.cantidad,d.precioUnitario,d.subtotal]);
   if(o.pago)await conn.execute('INSERT INTO LT_SYNC_PAGO VALUES (:1,:2,:3,:4,:5)',[String(o._id),o.pago.metodo||null,o.pago.estado,o.pago.monto??0,date(o.pago.fecha)]);
  }
  await conn.execute('DELETE FROM LT_SYNC_CONTROL');await conn.execute('INSERT INTO LT_SYNC_CONTROL VALUES (1,SYSTIMESTAMP)');
  const result=await syncSummary(conn);await conn.commit();return result;
 }catch(e){if(conn)await conn.rollback();throw e}finally{try{if(conn)await conn.close()}finally{syncRunning=false}}
});

app.get('/',(req,res)=>res.sendFile(path.join(__dirname,'..','index.html')));
(async()=>{await client.connect();db=client.db(process.env.DB_NAME||'LIBROTECH_EP3');await db.command({ping:1});app.listen(process.env.PORT||3000,'127.0.0.1',()=>console.log('MongoDB conectado: '+db.databaseName+' | http://127.0.0.1:3000'))})().catch(e=>{console.error(e);process.exit(1)});
