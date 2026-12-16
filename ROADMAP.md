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
- [x] Unificar controles, campos, botones, tarjetas y colores del panel con la identidad blush/rosa editorial de la tienda.
- [x] Adaptar la navegación del panel a pantallas pequeñas con barra inferior desplazable y safe-area.
- [x] Reforzar el responsive de la tienda en tablet, móvil y pantallas estrechas.
- [x] Limitar GSAP a las estadísticas del panel; retirar animaciones GSAP generales de hero, tarjetas y productos.
- [x] Eliminar la carga duplicada del generador QR y actualizar versiones de recursos para evitar caché antigua.
- [x] Ampliar validaciones estáticas para proteger vista de ventas, scripts únicos, responsive y alcance de animaciones.

- [x] Confirmar que `main` contiene tienda, panel, CSS, JavaScript y hero Dreamy.
- [x] Corregir README y documentación de arquitectura desactualizados.
- [x] Confirmar GitHub Pages habilitado con fuente GitHub Actions.
- [x] Crear workflow de despliegue estático limpio para `index.html`, `admin.html` y `assets/`.
- [x] Confirmar que la publicación funciona.
- [x] El propietario confirmó que aparece la portada y abre el panel administrativo.
- [x] Publicación completa de los cambios de interfaz y módulos desde `main` en el commit `5bda3ad`; workflow Deploy LAUS to GitHub Pages terminó en success.
- [ ] Comprobar desktop y móvil en las rutas principales después de las últimas implementaciones.
- [ ] Comprobar consola, red, fuentes, imágenes y caché del navegador.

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
- [x] Captura de costo unitario desde la última compra recibida para nuevas ventas.
- [x] Resumen de ingresos y margen estimado; el margen queda pendiente si faltan costos históricos.
- [x] Cupón asociado a solicitud/venta y consumo del cupón al registrar la venta.
- [x] Configuración base para proveedor de pagos, instrucciones, transportadoras y mensajes de envío.
- [x] Recuperación de carritos con separación entre datos de carrito y autorización de contacto.

### Pendiente para completar
- [ ] Probar desde navegador el flujo completo solicitud → confirmación → venta → descuento de inventario.
- [ ] Probar recepción de compra → inventario y movimiento.
- [ ] Completar edición de clientes, proveedores, cupones y órdenes de compra.
- [ ] Soportar órdenes de compra con varios productos en una sola operación.
- [ ] Mejorar historial detallado de cliente y trazabilidad del pedido.
- [ ] Añadir reportes de ventas por periodo, categoría, producto, margen y conversión.
- [ ] Integrar recuperación de carrito por WhatsApp/email solo con consentimiento.
- [ ] Implementar pagos en línea mediante un backend seguro y webhooks verificados.
- [ ] Implementar cotización, generación de guías y tracking de transportadora.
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
- [ ] Pruebas E2E de tienda y panel en navegador.
- [ ] Pruebas de RLS anónimo/autenticado con casos de acceso permitido y denegado.
- [ ] Prueba real de carga firmada de imágenes y lectura posterior.
- [ ] Prueba real de PDF: fuentes, imágenes, saltos de página, impresión y descarga.
- [ ] Prueba de cupones, carrito persistente y recuperación con consentimiento.
- [ ] Prueba de venta y recepción de compra con registros de QA controlados y reversibles.
- [ ] Pruebas móviles iOS/Android y escritorio.
- [ ] Auditoría de accesibilidad, rendimiento y errores de consola/red.
- [ ] Pruebas de integración de pagos y transportadora en sandbox cuando existan credenciales.

## Prioridad 5 — Lanzamiento oficial

- [ ] Definir si el repositorio debe ser privado. Actualmente es público; Pages público no garantiza privacidad del código.
- [ ] Resolver estrategia de previsualización privada si se cambia la visibilidad del repositorio.
- [ ] Crear y verificar Neon producción independiente; no reutilizar QA.
- [ ] Aplicar migraciones reproducibles revisadas en producción.
- [ ] Configurar Auth, dominios, CORS, RLS, Storage, Functions y secretos de producción.
- [ ] Configurar dominio propio, HTTPS, SEO y analítica.
- [ ] Completar políticas de privacidad, tratamiento de datos, envíos, cambios y devoluciones.
- [ ] Ejecutar checklist de aceptación.
- [ ] Obtener autorización expresa antes de cualquier promoción o lanzamiento oficial.

## Migraciones aplicadas en Neon QA

- `0006_commerce_operations.sql`: clientes, proveedores, compras, cupones, carritos abandonados y estados de pedido.
- `0007_coupon_tracking.sql`: atribución de cupones a solicitudes y ventas.
- `0008_atomic_sales_and_receiving.sql`: funciones transaccionales para ventas y recepción de compras.
- `0009_product_supplier_relation.sql`: relación producto-proveedor.
- `0010_sale_cost_snapshots.sql`: snapshot de costo unitario en detalle de ventas.
- `0011_consent_gated_analytics.sql`: configuración de GA4/Meta Pixel sujeta a consentimiento.

Las tablas nuevas se crearon vacías; no se cargaron datos de ejemplo. Los registros anteriores se conservaron.
