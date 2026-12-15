# LIBROTECH — Sistema de Gestión de una Librería Online

**Evaluación Final Transversal (EFT)** · Ingeniería en Informática · DUOC UC
**Equipo:** Ernceau Lorquette · Remy Wildeije

LIBROTECH es una librería online que gestiona **clientes, productos, pedidos y pagos** usando dos bases de datos que trabajan juntas:

| Capa | Tecnología | Rol en el proyecto |
|---|---|---|
| Base relacional | **Oracle (XEPDB1)** + PL/SQL | Modelo EP1/EP2, lógica de negocio con procedimientos, funciones, packages y triggers |
| Base NoSQL | **MongoDB** (`LIBROTECH_EP3`) | Operación diaria: colecciones `clientes`, `productos`, `pedidos`, `auditoria` |
| Backend | **Node.js + Express** | API REST que conecta la web con MongoDB y Oracle |
| Frontend | **HTML** (`web/index.html`) | Panel para CRUD y sección *Oracle PL/SQL* |

---

## 📁 Estructura del repositorio

```
LIBROTECH_EFT.sql                  Script SQL completo del proyecto
Evidencia de base de datos.docx    Evidencias de ejecución
EFT_LIBROTECH/
├── LIBROTECH_EFT_Informe.docx         Informe final
├── LIBROTECH_EFT_Presentacion.pptx    Presentación anterior
├── LIBROTECH_EFT_Presentacion_Final.pptx  Presentación final con evidencias (19 diapositivas)
├── LEEME.txt                          Pasos rápidos de sincronización
├── oracle/
│   ├── 01_modelo_nuevo.sql            Tablas base (solo si el esquema está vacío)
│   ├── 02_objetos.sql                 Procedimientos, funciones, package y triggers
│   ├── 03_bloques_ep1.sql             Bloques anónimos de prueba (EP1)
│   ├── 04_sincronizacion.sql          Tablas LT_SYNC_ y vista LT_SYNC_RESUMEN
│   └── EP2_original_referencia.sql    Histórico, NO ejecutar como instalación
├── mongodb/
│   ├── 01_setup_seed.js               Crea colecciones y datos de prueba
│   ├── 02_crud_validaciones.js        Pruebas CRUD y validaciones
│   └── 03_verificaciones.js           Consultas de verificación
├── web/
│   ├── index.html                     Interfaz web
│   └── backend/                       Servidor Express (server.js, package.json, .env.example)
└── evidencias/                        Capturas de pantalla
```

---

## 🗄️ Oracle — objetos principales

**Tablas base:** `categoria`, `cliente`, `producto`, `pedido`, `detalle_pedido`, `pago`, `LT_AUDITORIA`, `LT_RESUMEN_CLIENTE`
**Secuencias:** `SEQ_PEDIDO`, `SEQ_DETALLE`

| Tipo | Objeto | Para qué sirve |
|---|---|---|
| Procedimiento | `LT_SP_REGISTRAR_VENTA` | Registra una venta |
| Procedimiento | `LT_SP_RESUMEN_CLIENTE` / `LT_SP_RESUMEN_TODOS` | Genera resumen de compras por cliente |
| Función | `LT_FN_TOTAL_PEDIDO` | Calcula el total de un pedido |
| Función | `LT_FN_VENTAS_TOTALES` | Calcula las ventas totales |
| Package | `LT_PKG_GESTION` | Agrupa la lógica de gestión |
| Trigger | `LT_TRG_PRODUCTO_PRECIO` | Audita cambios de precio |
| Trigger | `LT_TRG_PEDIDO_SENTENCIA` | Trigger de sentencia sobre pedidos |

**Sincronización (04_sincronizacion.sql):** tablas `LT_SYNC_CLIENTE`, `LT_SYNC_PRODUCTO`, `LT_SYNC_PEDIDO`, `LT_SYNC_DETALLE`, `LT_SYNC_PAGO`, `LT_SYNC_CONTROL`, la vista `LT_SYNC_RESUMEN` y sus objetos `LT_SYNC_*` (package, funciones, procedimientos y triggers).

---

## 🌐 API REST (backend Express)

| Ruta | Descripción |
|---|---|
| `GET /api/status` | Estado de la conexión |
| `/api/clientes`, `/api/clientes/:id` | CRUD de clientes (MongoDB) |
| `/api/productos`, `/api/productos/:id` | CRUD de productos (MongoDB) |
| `/api/pedidos`, `/api/pedidos/:id` | CRUD de pedidos (MongoDB) |
| `/api/pedidos/:id/pago` | Registrar pago de un pedido |
| `GET /api/resumen` | Resumen de MongoDB |
| `GET /api/oracle/resumen` | Resumen desde Oracle (función + package) |
| `/api/oracle/sync` | Copia MongoDB → Oracle (tablas `LT_SYNC_`) |

---

## ▶️ Cómo ejecutarlo

**Requisitos:** Oracle XE (servicio `XEPDB1`), SQL Developer, MongoDB + Compass, Node.js.

1. **Oracle** (SQL Developer, con F5):
   - Si el esquema está vacío: `oracle/01_modelo_nuevo.sql` (una sola vez).
   - Luego `oracle/02_objetos.sql` y `oracle/03_bloques_ep1.sql`. Revisar `USER_ERRORS`.
   - Para la sincronización: `oracle/04_sincronizacion.sql` (una sola vez).
2. **MongoDB:** iniciar el servicio y conectar Compass a `mongodb://127.0.0.1:27017`.
   - Solo en una instalación de prueba: `mongosh mongodb://127.0.0.1:27017 mongodb/01_setup_seed.js`
   - ⚠️ Ese script **borra** las cuatro colecciones existentes.
3. **Backend** (PowerShell):
   ```powershell
   cd EFT_LIBROTECH/web/backend
   Copy-Item .env.example .env
   notepad .env        # usuario, contraseña y servicio de Oracle
   npm install
   npm start
   ```
4. **Navegador:** abrir http://127.0.0.1:3000 (Ctrl+F5). Probar el CRUD y la sección **Oracle PL/SQL → Sincronizar ahora**.
5. **Verificar en SQL Developer:**
   ```sql
   SELECT * FROM LT_SYNC_RESUMEN;
   ```

> XAMPP es opcional: Express sirve el HTML, no se necesita Apache ni MySQL.

---

## 🎤 Guía para la presentación

Archivo: `EFT_LIBROTECH/LIBROTECH_EFT_Presentacion_Final.pptx` (cada diapositiva trae notas del orador).

1. **Problema:** una librería online necesita gestionar clientes, catálogo, pedidos y pagos.
2. **Solución:** arquitectura híbrida con Oracle (relacional + PL/SQL) y MongoDB (documentos).
3. **Modelo Oracle:** mostrar tablas y relaciones (`cliente → pedido → detalle_pedido → producto`, `pedido → pago`).
4. **PL/SQL:** demostrar un procedimiento (`LT_SP_REGISTRAR_VENTA`), una función (`LT_FN_VENTAS_TOTALES`), el package y un trigger de auditoría.
5. **MongoDB:** mostrar colecciones en Compass y las validaciones de esquema.
6. **Demo web:** crear un cliente/producto/pedido, registrar pago.
7. **Integración:** botón *Sincronizar ahora* y consulta `SELECT * FROM LT_SYNC_RESUMEN;`.
8. **Evidencias:** carpeta `evidencias/` y `Evidencia de base de datos.docx`.

### Puntos a explicar si preguntan
- La sincronización es **manual y unidireccional (MongoDB → Oracle)**. Reemplaza solo las tablas `LT_SYNC_` dentro de una transacción Oracle.
- No modifica las tablas EP1/EP2 ni sincroniza la auditoría.
- No se deben editar datos durante la copia: MongoDB *standalone* no ofrece snapshot multi-colección.
- Las ventas de Oracle y las de MongoDB son **conjuntos independientes**: no se suman.
- El archivo `.env` con credenciales **no se sube** al repositorio (solo `.env.example`).
