# Arquitectura técnica — LAU'S Accesorios

## 1. Principios

1. Mantener una única fuente de verdad para catálogo, inventario, promociones y configuración.
2. Separar storefront, panel administrativo, cliente de servicios y persistencia.
3. Mantener Neon QA aislado de cualquier entorno de producción.
4. Aplicar autorización en backend/DB mediante RLS y funciones; no confiar en ocultar controles de interfaz.
5. No crear autenticación paralela, API de negocio paralela ni servicios duplicados.
6. La rama GitHub `main` integra el trabajo actual; su publicación sigue siendo no oficial hasta aprobación explícita.

## 2. Estructura del repositorio

- `index.html`: punto de entrada de la tienda.
- `admin.html`: punto de entrada de LAU'S STUDIO.
- `assets/config.js`: endpoints y parámetros del entorno Neon QA.
- `assets/neon-client.js`: inicialización del SDK Neon Data API/Auth.
- `assets/storefront.css`, `assets/storefront.js`: presentación y comportamiento de tienda.
- `assets/admin.css`, `assets/admin.js`: presentación y comportamiento administrativo.
- `assets/motion.js`: animaciones GSAP y movimiento de interfaz.
- Analítica externa GA4/Meta Pixel: se carga únicamente después de consentimiento explícito.
- `backend/functions/image-signer/`: firmador de URLs temporales para Object Storage.
- `db/migrations/0006–0017`: módulos comerciales, cupones, operaciones transaccionales, relación con proveedores, costos de venta y configuración de analítica con consentimiento.
- `db/migrations/`: cambios versionados del esquema y políticas.\n- `tests/commerce-contract.test.mjs`: pruebas de contratos de seguridad, comercio, variantes, reportes y consentimiento.\n- `tests/e2e-public.mjs`: aceptación Playwright post-despliegue, sin crear pedidos/leads reales.
- `scripts/`: verificaciones estáticas.
- `.github/workflows/`: automatización CI.

## 3. Arquitectura de ejecución

```text
Navegador
  ├── index.html
  │    ├── storefront.css
  │    ├── config.js
  │    ├── neon-client.js
  │    ├── motion.js / GSAP
  │    └── storefront.js
  └── admin.html
       ├── admin.css
       ├── config.js
       ├── neon-client.js
       └── admin.js

Neon QA
  ├── Neon Auth
  ├── Neon Data API / PostgREST
  ├── PostgreSQL + RLS
  ├── Object Storage (laus-product-images)
  ├── Neon Function lausimgupload (URLs firmadas)
  ├── register_sale_from_lead (venta atómica + descuento de stock)
  └── receive_purchase_order (recepción atómica + aumento de stock)
```

## 4. Base de datos y seguridad

- Proyecto Neon QA: `dawn-cherry-24723488`.
- Branch QA: `br-broad-block-bc99rqv7`.
- Data API expone el esquema público; permisos efectivos dependen de grants y RLS.
- El rol anónimo puede leer únicamente catálogo/configuración pública autorizada y registrar eventos/solicitudes en las tablas habilitadas.
- El rol anónimo no debe acceder a perfiles administrativos, inventario privado, movimientos, ventas, ítems de venta ni leads privados.
- Las operaciones privadas exigen sesión Neon Auth y validación del perfil administrador.
- Las fotos se guardan en Object Storage; la Function `lausimgupload` firma operaciones de carga y no debe administrar entidades comerciales.
- No usar Neon `main` ni credenciales de producción hasta crear y aprobar un plan de promoción separado.

## 5. Módulos de la tienda

- Portada y navegación.
- Catálogo y filtros por categoría.
- Búsqueda.
- Detalle de producto.
- Disponibilidad inmediata.
- Colecciones y promociones.
- Carrito lateral.
- Solicitud de compra por WhatsApp.
- Registro de eventos de navegación e intención de compra.

## 6. Módulos administrativos

- Dashboard.
- Pedidos WhatsApp / seguimiento de conversaciones.
- Catálogo y carga de productos.
- Importación CSV y herramientas de importación asistida desde imágenes/PDF.
- Reseñas.
- Analítica.
- Inventario y movimientos.
- Promociones.
- Colecciones y catálogos.
- Informes / PDF y QR.
- Clientes e historial de ventas.
- Proveedores y órdenes de compra.
- Cupones y carritos abandonados.
- Ventas confirmadas y margen estimado.
- Configuración.

La navegación y el código pueden contener vistas o componentes aún pendientes de prueba funcional completa. La presencia de una pantalla o función en el código no se considera evidencia de que el flujo E2E esté aprobado.

## 7. Publicación y entornos

- GitHub `main`: integración actual y previsualización no oficial.
- GitHub Pages: publicación estática habilitada con workflow `.github/workflows/deploy-pages.yml`; publica `index.html`, `admin.html` y `assets/` desde `main`.
- Neon QA: backend actualmente configurado.
- Neon `main`: no modificar.
- La CI estática verifica sintaxis/rutas/estructura, pero no sustituye el despliegue ni las pruebas de navegador.

## 8. Decisiones de diseño

El referente de experiencia es Jumpseller para patrones de comercio electrónico: navegación clara, fichas de producto completas, filtros, estados de carrito, transiciones discretas y responsive. LAUS conserva su propia marca, paleta, tipografía, fotografías, textos y composición Dreamy Coquette. No copiar código, ilustraciones ni activos propietarios de Jumpseller.

## 9. Riesgos y límites conocidos

- La configuración del frontend está conectada a QA; no debe considerarse producción.
- La base de datos QA tiene pocos registros reales para probar todos los estados y reportes.
- La carga real de imágenes firmada necesita prueba completa en navegador.
- La exportación PDF requiere validación de impresión y paginación en navegador.
- La compra termina en WhatsApp; no existe checkout/pago online activo. El panel bloquea la activación hasta desplegar una integración segura.
- No existe todavía ciclo integral de envíos, tracking, conciliación de pagos o compras a proveedores.
