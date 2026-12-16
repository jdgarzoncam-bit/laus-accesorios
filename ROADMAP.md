# Plan maestro de finalización — LAU'S Accesorios

Este documento es la fuente de verdad del alcance acordado en el hilo de continuidad. No se abre una nueva línea de producto: se termina y valida lo ya definido.

## Entornos y reglas permanentes

- GitHub `main`: integración del desarrollo actual y previsualización no oficial.
- GitHub Pages: publicación automática desde `main`; no equivale al lanzamiento comercial.
- Neon QA: `dawn-cherry-24723488`, branch `br-broad-block-bc99rqv7`.
- Neon `main`: intacto; no ejecutar migraciones ni pruebas allí.
- Preservar catálogo, fotografías, usuarios, configuración y registros existentes.
- Conservar las ramas históricas.
- No activar pagos ni automatizar envíos sin credenciales comerciales y pruebas de webhooks.
- No marcar un módulo como terminado solo porque exista su pantalla o su SQL: requiere prueba funcional.

## Prioridad 1 — Estabilización de acceso y publicación

### Correcciones integrales de interfaz y acceso (16 dic 2026)
- [x] Corregir el bloqueo del panel: el código eliminaba la vista `#sales` mientras `renderCommerceModules()` escribía sus métricas; esto provocaba `Cannot set properties of null (setting 'textContent')` durante la carga y mantenía el acceso bloqueado.
- [x] Restaurar la vista de ventas y endurecer el manejo de errores de Neon Auth y carga de datos.
- [x] Unificar controles, campos, botones, tarjetas, navegación lateral e indicadores del panel con la identidad blush/rosa editorial de la tienda.
- [x] Adaptar la navegación del panel a pantallas pequeñas con barra inferior desplazable y safe-area.
- [x] Reforzar el responsive de la tienda en tablet, móvil y pantallas estrechas.
- [x] Limitar GSAP a las estadísticas del panel; retirar animaciones GSAP generales de hero, tarjetas y productos.
- [x] Eliminar la carga duplicada del generador QR y actualizar versiones de recursos para evitar caché antigua.
- [x] Ampliar validaciones estáticas para proteger vista de ventas, scripts únicos, responsive y alcance de animaciones.
- [x] Corregir el parser numérico del contador GSAP (antes descartaba los dígitos); mantener el movimiento exclusivamente en `.shell .metric`.
- [x] Añadir contratos de exportación de imagen Instagram y PDF, además de prueba E2E de CORS/canvas para imágenes de producto.
- [x] Evitar colisiones de artefactos `github-pages` en reintentos mediante nombres únicos por ejecución e intento.

- [x] Confirmar que `main` contiene tienda, panel, CSS, JavaScript y hero Dreamy.
- [x] Corregir README y documentación de arquitectura desactualizados.
- [x] Confirmar GitHub Pages habilitado con fuente GitHub Actions.
- [x] Crear workflow de despliegue estático limpio para `index.html`, `admin.html` y `assets/`.
- [x] Confirmar que la publicación funciona.
- [x] El propietario confirmó que aparece la portada y abre el panel administrativo.
- [x] GitHub Pages publica automáticamente desde `main`; el último despliegue verificado corresponde al commit `3baf24010b232556a81371f83a7a00d16a756cb4`.
- [x] Comprobar desbordamiento responsive en Playwright a 1440, 768 y 390 px en la tienda y 390 px en la puerta del panel.
- [ ] Aceptación visual manual de todas las rutas en escritorio, tablet, iOS y Android.
- [ ] Auditoría de consola, red, fuentes, carga de todos los recursos y caché en navegador real; la E2E actual detecta errores JavaScript no controlados y valida la imagen principal.


### Decisiones de acceso y cuentas administrativas
- [x] Registro público deshabilitado en Neon Auth; inicio de sesión por correo y contraseña habilitado.
- [x] Dominio de GitHub Pages autorizado en Neon Auth; localhost permitido únicamente para QA.
- [x] Límite de tres perfiles administradores aplicado mediante trigger transaccional en PostgreSQL.
- [ ] Implementar y probar el flujo privado de invitación para las dos cuentas adicionales; hoy existe un solo administrador, no hay organizaciones ni invitaciones activas. Requiere definir los dos correos destinatarios y habilitar el envío de invitaciones.
- [ ] Validar inicio de sesión real, persistencia, cierre, expiración y autorización de módulos con la cuenta propietaria; no guardar ni solicitar la contraseña en el repositorio.

## Prioridad 2 — Experiencia de tienda inspirada en Jumpseller, con identidad LAUS

### Ya implementado en código
- [x] Mantener hero Dreamy Coquette, paleta editorial, tipografías y recursos visuales propios.
- [x] Ordenamiento de catálogo: recomendados, precio ascendente/descendente, recientes y nombre.
- [x] Persistencia local de la bolsita y recuperación del estado al volver a la tienda.
- [x] Aplicación de cupones activos con validación de vigencia, límite y compra mínima.
- [x] Captura de carrito abandonado solo cuando la opción está habilitada; el contacto requiere consentimiento expreso.
- [x] Enlaces directos a ficha de producto mediante parámetro `?producto=`.
- [x] Metadatos SEO, Open Graph, Twitter Card y datos estructurados de tienda.
- [x] Configuración de GA4 y Meta Pixel con banner de consentimiento; los scripts externos solo se cargan tras aceptación explícita.
- [x] QR descargable para producto publicado y para la tienda.
- [x] Preferencias de privacidad reabribles desde el pie de la tienda.
- [x] Mantener las solicitudes por WhatsApp como canal de cierre de compra de esta etapa.

### Pendiente de validación y refinamiento
- [ ] Comparativa visual completa con Jumpseller: cabecera, menú, categoría, ficha, carrito y móvil.
- [ ] Refinar navegación y búsqueda, jerarquía de categorías y estados vacíos.
- [ ] Mejorar galería y ficha de producto en móvil.
- [ ] Verificar accesibilidad, teclado, contraste, movimiento reducido y foco.
- [ ] Probar persistencia de carrito, cupones y enlaces QR en navegadores reales.

## Prioridad 3 — Operación comercial y administración

### Ya implementado en código / Neon QA
- [x] Tablas nuevas de clientes, proveedores, órdenes de compra, detalle de compra, cupones y carritos abandonados.
- [x] Relación opcional de producto con proveedor registrado.
- [x] Vistas administrativas de clientes, proveedores, órdenes de compra, cupones y ventas.
- [x] Edición de clientes y proveedores.
- [x] Órdenes de compra con múltiples productos y costos por línea.
- [x] Ciclo de estados para solicitudes: solicitud, confirmado, pagado, preparando, enviado, entregado y cancelado.
- [x] Campos de estado de pago, transportadora, guía, dirección y notas internas.
- [x] Conversión explícita de solicitud confirmada a venta; no se crea una venta por un clic a WhatsApp.
- [x] Función transaccional de registro de venta que valida inventario, descuenta existencias y registra movimientos.
- [x] Función transaccional de recepción de orden de compra que suma inventario y registra movimientos.
- [x] Creación/edición atómica de órdenes de compra; edición restringida a borradores y recepción bloqueada hasta estado enviado.
- [x] Gestión de variantes sin borrado destructivo: variantes retiradas se desactivan y conservan referencias históricas; el panel permite crear, editar y desactivar variantes.
- [x] Ajustes manuales de inventario desde el panel con tipo de movimiento, selección de variante, bloqueo de stock negativo y bitácora visible.
- [x] Ajustes de inventario atómicos, auditados y con bloqueo de stock negativo.
- [x] Snapshot de variante en compras/ventas y trazabilidad en movimientos de inventario.
- [x] Contacto manual de carritos abandonados condicionado a consentimiento expreso.
- [x] Paginación para superar el límite de 100 filas de Neon Data API en catálogo, existencias y módulos administrativos.
- [x] Captura de costo unitario desde la última compra recibida para nuevas ventas.
- [x] Resumen de ingresos y margen estimado; el margen queda pendiente si faltan costos históricos.
- [x] Cupón asociado a solicitud/venta y consumo del cupón al registrar la venta.
- [x] Configuración base para proveedor de pagos, instrucciones, transportadoras y mensajes de envío.
- [x] Recuperación de carritos con separación entre datos de carrito y autorización de contacto.

### Pendiente para completar
- [ ] Probar desde navegador el flujo completo solicitud → confirmación → venta → descuento de inventario.
- [ ] Probar desde el panel la recepción de compra → inventario y movimiento; la función SQL ya pasó prueba transaccional automatizada en QA.
- [x] Edición de productos, clientes y proveedores; edición de variantes, cupones y órdenes de compra mientras permanezcan en borrador. Las órdenes enviadas/recibidas quedan protegidas.
- [x] Historial de ventas por cliente con productos, variantes, estado y pago cuando la venta tiene cliente asociado.
- [x] Creación y edición atómica de órdenes de compra con hasta 50 líneas y variantes por producto.
- [x] Registrar la variante, referencia, precio y costo en las líneas de venta; historial de ventas por producto y variante.
- [x] Línea de tiempo por cliente con solicitudes WhatsApp, ventas, pagos, transportadora, guía, dirección, hitos de envío y estado de reembolso total.\n- [ ] Modelar devoluciones parciales, inspección de producto y reposición/merma de inventario; hoy el sistema solo representa reembolso total mediante el estado de venta.
- [x] Informes con rango de fechas, ventas por día, producto, categoría, costos conocidos, margen y conversión; exportación CSV.
- [x] Acciones manuales de contacto de carrito por WhatsApp/email, visibles únicamente cuando existe consentimiento expreso.
- [ ] Implementar pagos en línea mediante un backend seguro y webhooks verificados; no hay credenciales de vendedor ni secreto de webhook.
- [ ] Implementar cotización, generación de guías y tracking de transportadora; falta cuenta/API, NIT remitente, dirección de origen, dimensiones y reglas de tarifas.
- [ ] Validar promociones y cupones en el cálculo final y su aplicación en todos los canales.
- [ ] Configurar IDs reales de GA4 y Meta Pixel, validar eventos y publicar la política de privacidad.

### Dependencias externas
- Pasarela recomendada para evaluar primero: Mercado Pago Checkout Pro mediante Orders API, con webhooks verificados. PayU queda como alternativa.
- Transportadora recomendada para evaluar primero: Coordinadora, por su API documentada para guías y tracking; Servientrega queda como alternativa.
- Para pagos: cuenta de vendedor, credenciales de prueba y producción, secreto de webhook y datos legales/comerciales.
- Para envíos: cuenta/credenciales de API, NIT remitente, dirección de origen, dimensiones/peso del paquete, reglas de cobertura y tarifas.
- Ninguna credencial secreta se guardará en HTML, JavaScript del navegador ni GitHub.

## Prioridad 4 — Seguridad, calidad y pruebas

- [x] RLS habilitado en las seis tablas nuevas.
- [x] Políticas administrativas para clientes, proveedores, compras y cupones.
- [x] Lectura pública limitada a cupones activos y vigentes.
- [x] Inserción anónima limitada para carritos; lectura reservada a administradores.
- [x] Funciones críticas SECURITY DEFINER con validación de administrador y ejecución restringida a authenticated.
- [x] GitHub Actions valida sintaxis JavaScript y archivos estáticos; ejecuciones recientes de Static QA han pasado.
- [x] Añadir Playwright E2E post-despliegue para catálogo, búsqueda, ordenamiento, ficha, carrito persistente, eliminación, responsive y puerta de acceso administrativo.
- [x] Confirmar E2E post-despliegue en Chromium: catálogo, búsqueda, ordenamiento, ficha, todas las imágenes públicas del catálogo y lectura CORS/canvas, carrito persistente, eliminación, responsive y puerta administrativa.
- [x] Verificar por catálogo de PostgreSQL que las 25 tablas públicas tienen RLS habilitado.
- [x] Verificar privilegios anónimos y ejecución restringida de funciones comerciales: el rol anónimo no puede administrar productos, perfiles ni ejecutar funciones críticas.
- [ ] Ejecutar pruebas de solicitudes HTTP con sesiones anónimas y administrativas reales para cada política.
- [x] Verificar en QA dos registros `product_images` y dos objetos existentes en `laus-product-images`; el producto 1100 ya tiene imagen.
- [x] Playwright confirma carga de imagen pública y lectura desde canvas para la exportación de Instagram.
- [ ] Repetir carga nueva y actualización de fotografía desde una sesión administrativa real; no se automatiza con credenciales personales.
- [ ] Prueba real de PDF: fuentes, imágenes, saltos de página, impresión y descarga.
- [ ] Prueba de cupones, carrito persistente y recuperación con consentimiento.
- [ ] Prueba de venta y recepción de compra con registros de QA controlados y reversibles.
- [ ] Pruebas móviles iOS/Android y escritorio.
- [ ] Auditoría de accesibilidad, rendimiento y errores de consola/red.
- [ ] Pruebas de integración de pagos y transportadora en sandbox cuando existan credenciales.

## Prioridad 5 — Lanzamiento oficial

- [ ] Definir si el repositorio debe ser privado o mantener código público con escritura restringida. Actualmente es público; Pages público no garantiza privacidad del código.
- [ ] Resolver estrategia de previsualización privada si se cambia la visibilidad del repositorio; no convertirlo a privado sin comprobar el plan de GitHub Pages.
- [ ] Crear y verificar Neon producción independiente; no reutilizar QA.
- [ ] Aplicar migraciones reproducibles revisadas en producción.
- [ ] Configurar Auth, dominios, CORS, RLS, Storage, Functions y secretos de producción.
- [ ] Configurar dominio propio, HTTPS, SEO y analítica.
- [ ] Completar políticas de privacidad, tratamiento de datos, envíos, cambios y devoluciones.
- [ ] Ejecutar checklist de aceptación.
- [ ] Obtener autorización expresa antes de cualquier promoción o lanzamiento oficial.


### Estado de QA verificado el 16 dic 2026
- Neon QA está `ready` y contiene 25 tablas públicas con RLS habilitado.
- Neon `main` permanece sin tablas de aplicación; no se han aplicado migraciones ni pruebas allí.
- La base QA conserva 2 productos publicados, 7 categorías, 2 registros de imagen, 2 objetos en Storage y 1 perfil administrador. No se encontraron registros temporales de pruebas.
- El producto de referencia `1100` está publicado y ya tiene fotografía registrada; el pendiente antiguo de recuperación quedó resuelto.
- Los ajustes de pagos, transportadoras y analítica externa están desactivados y sin credenciales/IDs: no deben activarse con datos ficticios.
- El repositorio GitHub sigue siendo público. La intención de restringir el acceso a `main` debe resolverse sin cambiar la visibilidad hasta verificar el impacto sobre GitHub Pages y el plan de GitHub.
- La función activa `lausimgupload` continúa en su despliegue 3, que es el último despliegue completado. Un intento de endurecimiento CORS no pudo empaquetarse correctamente y se revirtió del código para mantener sincronizados el repositorio y el servicio activo; queda como tarea de seguridad antes de producción.

## Migraciones aplicadas en Neon QA

- `0006_commerce_operations.sql`: clientes, proveedores, compras, cupones, carritos abandonados y estados de pedido.
- `0007_coupon_tracking.sql`: atribución de cupones a solicitudes y ventas.
- `0008_atomic_sales_and_receiving.sql`: funciones transaccionales para ventas y recepción de compras.
- `0009_product_supplier_relation.sql`: relación producto-proveedor.
- `0010_sale_cost_snapshots.sql`: snapshot de costo unitario en detalle de ventas.
- `0011_consent_gated_analytics.sql`: configuración de GA4/Meta Pixel sujeta a consentimiento.
- `0012_commerce_integrity_and_purchase_orders.sql`: límites de inserción anónima, compras atómicas, inventario por variante y registro de ventas recalculado en servidor.
- `0013_edit_draft_purchase_orders.sql`: edición atómica de órdenes de compra en borrador.
- `0014_paginated_public_stock.sql`: lectura paginada de existencias públicas.
- `0015_atomic_inventory_and_variants.sql`: ajustes de inventario auditados y sincronización no destructiva de variantes.
- `0016_public_lead_status_server_owned.sql`: estado inicial de solicitud asignado por PostgreSQL, no por el navegador.
- `0017_sale_requires_published_products.sql`: solo se convierten en ventas los productos que siguen publicados al confirmar la solicitud.

Las tablas nuevas se crearon vacías; no se cargaron datos de ejemplo. Los registros anteriores se conservaron.


## Ejecución técnica adicional — 15/16 dic 2026

- [x] Aplicar y probar las migraciones 0012–0015 exclusivamente en Neon QA.
- [x] Probar el cálculo de venta sin confiar en nombres, referencias, precios ni descuentos enviados por el navegador.
- [x] Probar cupón, promoción, stock bloqueado, venta idempotente y rechazo de sobreventa.
- [x] Probar recepción de compra y persistencia de variantes/costos.
- [x] Probar rechazo de edición en órdenes enviadas.
- [x] Probar ajustes de stock con historial y rechazo de stock negativo.
- [x] Añadir suite de contratos Node.js y pruebas Playwright post-despliegue.
- [x] Inspeccionar Static QA: 24 pruebas de contrato aprobadas (24/24) en el commit `6e7c16667ef534472f14b2f655fb5cc29ce924fc`.
- [x] Inspeccionar GitHub Pages y Playwright post-deploy: workflow `49854472375` completado en success sobre el commit `6e7c16667ef534472f14b2f655fb5cc29ce924fc`.
- [x] Revalidar el workflow final tras las últimas actualizaciones de documentación y confirmar el SHA definitivo.
