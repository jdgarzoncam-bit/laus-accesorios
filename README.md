# LAU'S Accesorios

Tienda digital de joyería, accesorios y moda. Este repositorio contiene el proyecto completo en desarrollo; **la rama `main` es el punto de integración y previsualización no oficial**, no una declaración de lanzamiento comercial.

## Abrir la plataforma

- **Tienda pública de validación:** https://jdgarzoncam-bit.github.io/laus-accesorios/
- **Panel administrativo:** https://jdgarzoncam-bit.github.io/laus-accesorios/admin.html
- **Código fuente:** https://github.com/jdgarzoncam-bit/laus-accesorios/tree/main

> Si estás viendo esta página dentro de GitHub, estás viendo el README del repositorio, no la tienda. Abre la dirección de GitHub Pages anterior para visualizar el storefront.

## Estado y reglas de trabajo

- Rama principal de integración: `main`.
- Las ramas `feat/storefront-admin-foundation` y `feat/laus-dreamy-hero` se conservan como referencias históricas; no se eliminan sin autorización.
- La publicación desde `main` es una **previsualización pública de desarrollo**, no el lanzamiento oficial de LAUS. El repositorio también es actualmente público.
- El frontend apunta actualmente a **Neon QA**. No cambiar a Neon producción ni promover datos sin autorización expresa.
- No borrar ni reemplazar productos, imágenes, usuarios, registros o configuración existentes durante QA.
- CI ejecuta validaciones estáticas, **24 pruebas de contrato Node.js** y Playwright E2E de la tienda pública y la puerta de acceso administrativa.
- La prueba automatizada comprueba el formulario de acceso, pero no inicia sesión con credenciales personales ni crea usuarios administrativos de prueba.

## Arquitectura vigente

| Capa | Implementación |
|---|---|
| Tienda | HTML5 en `index.html`, CSS en `assets/storefront.css`, lógica en `assets/storefront.js` |
| Panel | HTML5 en `admin.html`, estilos en `assets/admin.css`, lógica en `assets/admin.js` |
| Cliente backend | `assets/neon-client.js` y configuración en `assets/config.js` |
| Base de datos y API | PostgreSQL + Neon Data API (PostgREST), con RLS |
| Identidad | Neon Auth |
| Fotografías | Neon Object Storage; bucket `laus-product-images` |
| Firma de carga | Neon Function `lausimgupload`, limitada a firmar cargas de imágenes |
| Operaciones comerciales | Funciones PostgreSQL transaccionales para ventas, compras, variantes, ajustes de inventario y paginación pública |
| Analítica externa | GA4 y Meta Pixel configurables, sujetos a consentimiento explícito |
| Movimiento | `assets/motion.js` + GSAP, limitado a estadísticas del panel; el hero conserva movimiento decorativo CSS |
| Automatización | GitHub Actions: calidad estática, contratos Node.js y pruebas Playwright post-despliegue |

El frontend actual es **HTML, CSS y JavaScript nativo**, sin React, TypeScript, Vite ni paso de compilación. `package.json` se utiliza para ejecutar herramientas de validación y pruebas, no para construir el storefront.

## Funciones existentes

### Tienda
- Portada editorial Dreamy/Coquette con cielo, nubes y joyería ilustrada.
- Navegación por categorías, catálogo, búsqueda, ordenamiento y detalle de producto.
- Disponibilidad inmediata independiente del catálogo general.
- Colecciones, promociones, imágenes y variantes de producto.
- Carrito lateral persistente y envío de solicitudes a WhatsApp.
- No hay pasarela de pago ni checkout transaccional en esta etapa.

### LAU'S STUDIO
- Dashboard e indicadores de visitas e intención de compra.
- Catálogo: productos, categorías, precios, fotografías, carga CSV y herramientas de importación.
- Edición de productos y variantes; las variantes retiradas se desactivan, no se eliminan.
- Pedidos/solicitudes recibidas por WhatsApp (no equivalen a ventas pagadas).
- Reseñas y analítica.
- Inventario por producto y variante, ajustes atómicos y movimientos auditables.
- Proveedores, órdenes de compra, edición de borradores y recepción transaccional.
- Promociones, cupones editables, colecciones y catálogos.
- Clientes con línea de tiempo de solicitudes WhatsApp, ventas, pagos, transportadoras, guías y reembolsos completos asociados.
- Informes por periodo, producto, categoría, costos conocidos, margen y conversión; exportación CSV y catálogo PDF.
- Contacto manual de carritos abandonados únicamente con consentimiento expreso.
- Configuración de tienda.

## Entorno de datos de validación

La configuración actual de `assets/config.js` apunta al proyecto Neon `dawn-cherry-24723488`, rama QA `br-broad-block-bc99rqv7`. La rama Neon `main` no se debe tocar en esta etapa.

- Neon Data API y Neon Auth son los servicios de datos e identidad.
- El rol anónimo solo puede leer los datos públicos autorizados por RLS e insertar los campos mínimos de solicitudes, carritos y eventos.
- El estado interno de una solicitud lo establece PostgreSQL, no el navegador.
- Las operaciones administrativas validan identidad y perfil administrador.
- `lausimgupload` solo emite URLs firmadas para carga de archivos; no es una API de negocio.
- Las migraciones `0006` a `0017` amplían el esquema de QA sin eliminar registros anteriores.
- Las consultas de catálogo, inventario y administración se paginan para superar el límite de 100 filas de Neon Data API.
- No reintroducir la función eliminada `lausapi` ni crear un segundo sistema de autenticación o acceso a datos.

## Ejecución local

Desde la carpeta raíz del repositorio:

```powershell
py -m http.server 8000
```

- Tienda: http://localhost:8000/
- Panel: http://localhost:8000/admin.html

## Documentación de continuidad

- [Arquitectura técnica](ARCHITECTURE.md)
- [Plan de trabajo y validación](ROADMAP.md)
- [Contrato de API y funciones PostgreSQL](docs/BACKEND_API_CONTRACT.md)

## Referencia de diseño

Jumpseller se utiliza como referencia de patrones de navegación, jerarquía editorial, filtros, páginas de producto, carrito lateral y adaptación móvil. La implementación conserva la identidad visual y los contenidos de LAUS; no copia código, recursos gráficos ni elementos protegidos de terceros.
