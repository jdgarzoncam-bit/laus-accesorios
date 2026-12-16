# Plan de ejecución — LAU'S Accesorios

## Prioridad 1 — Recuperar visualización y estabilizar la publicación

- [x] Confirmar que `main` contiene `index.html`, `admin.html`, los estilos, scripts y el hero Dreamy.
- [x] Confirmar que el storefront usa HTML/CSS/JS nativo, no React/Vite.
- [x] Corregir la documentación obsoleta que describía otra arquitectura y otra política de ramas.
- [x] Confirmar en GitHub Settings que Pages está habilitado; la fuente es GitHub Actions.
- [x] Despliegue de GitHub Pages completado desde `main` (commit `e452704`). La página todavía requiere aceptación visual en navegador.
- [ ] Validación visual desktop y móvil: portada, menú, catálogo, ficha, carrito y WhatsApp.
- [ ] Validación visual del panel: login, navegación, catálogo, inventario, colecciones, promociones, reportes y configuración.

**Importante:** la captura de la portada del repositorio en GitHub muestra el README; no es la URL de la tienda. La URL de Pages esperada es `https://jdgarzoncam-bit.github.io/laus-accesorios/`.

## Prioridad 2 — Evolución UX inspirada en Jumpseller

- [ ] Auditoría comparativa de navegación y estructura de tienda.
- [ ] Rediseño de cabecera, menú móvil, búsqueda y navegación por categorías.
- [ ] Ficha de producto con galería, variantes, disponibilidad y CTA claro.
- [ ] Carrito lateral con resumen y estados vacíos/cargados.
- [ ] Filtros y ordenamiento accesibles.
- [ ] Microinteracciones, transiciones, skeletons y estados de carga/error.
- [ ] Optimización responsive y accesibilidad.
- [ ] Mantener el lenguaje visual propio de LAUS; no copiar recursos protegidos.

## Prioridad 3 — Mejoras comerciales y operativas

- [ ] Ciclo de vida de pedidos: recibido, confirmado, pagado, preparando, enviado, entregado, cancelado.
- [ ] Pagos online (seleccionar proveedor colombiano y obtener credenciales/cuenta).
- [ ] Cotización y seguimiento de envíos (seleccionar transportadoras y credenciales).
- [ ] Recuperación de carritos con consentimiento y plantillas de WhatsApp/email.
- [ ] Clientes e historial de compras.
- [ ] Proveedores, órdenes de compra, costo unitario y margen.
- [ ] Cupones y reglas de descuento.
- [ ] SEO por producto/categoría, metadatos y datos estructurados.
- [ ] Analítica de conversión y campañas (GA4/Meta Pixel, con consentimiento y configuración).
- [ ] QR por producto y catálogo físico/digital.

## Prioridad 4 — Pruebas y robustecimiento

- [ ] Pruebas E2E en navegador para tienda y panel.
- [ ] Pruebas de RLS y permisos por rol.
- [ ] Carga de imágenes: firma, PUT, persistencia y visualización.
- [ ] PDF: carga de fuentes/imágenes, saltos de página y descarga/impresión.
- [ ] Pruebas con catálogo representativo, sin crear datos ficticios persistentes.
- [ ] Pruebas móviles en iOS y Android.
- [ ] Revisión de errores de consola, red, accesibilidad y rendimiento.

## Prioridad 5 — Preparación de lanzamiento oficial

- [ ] Decidir la visibilidad del repositorio: actualmente es público; para que solo el propietario pueda leer el código, debe hacerse privado. Antes de hacerlo hay que confirmar el impacto en GitHub Pages según el plan de GitHub.
- [ ] Crear/validar entorno Neon de producción independiente.
- [ ] Migraciones revisadas y reproducibles; no copiar datos QA indiscriminadamente.
- [ ] Configurar Auth, dominios, CORS, RLS, Storage y Functions en producción.
- [ ] Secretos y variables separados por entorno.
- [ ] Dominio, HTTPS, SEO, analítica y políticas legales.
- [ ] Checklist de aceptación y autorización expresa para publicar oficialmente.

## Dependencias que debe decidir el propietario

1. Pasarela de pago preferida y cuenta comercial verificada.
2. Transportadora(s), cobertura y cuenta/credenciales de integración.
3. Política de envíos, tiempos, costos, cambios y devoluciones.
4. Datos reales de proveedores, costos y márgenes.
5. Canal de recuperación de carrito y consentimiento del cliente.
6. Decisión de privacidad del repositorio y plan de GitHub para Pages privado.
