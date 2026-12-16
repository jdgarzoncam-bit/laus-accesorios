# LAU'S Accesorios

Tienda digital de joyería, accesorios y moda. Este repositorio contiene el proyecto completo en desarrollo; **la rama `main` es el punto de integración y previsualización no oficial**, no una declaración de lanzamiento comercial.

## Abrir la plataforma

- **Tienda pública de validación:** https://jdgarzoncam-bit.github.io/laus-accesorios/
- **Panel administrativo:** https://jdgarzoncam-bit.github.io/laus-accesorios/admin.html
- **Código fuente:** https://github.com/jdgarzoncam-bit/laus-accesorios/tree/main

> Si estás viendo esta página dentro de GitHub, estás viendo el README del repositorio, no la tienda. Abre la dirección de GitHub Pages anterior para visualizar el storefront. Si la dirección de Pages muestra un error o no carga la tienda, revisa la configuración de Pages y el último despliegue; los workflows de validación estática por sí solos no publican el sitio.

## Estado y reglas de trabajo

- Rama principal de integración: `main`.
- Las ramas `feat/storefront-admin-foundation` y `feat/laus-dreamy-hero` se conservan como referencias históricas; no se eliminan sin autorización.
- La publicación desde `main` es una **previsualización pública de desarrollo**, no el lanzamiento oficial de LAUS. El repositorio también es actualmente público.
- El frontend apunta actualmente a **Neon QA**. No cambiar a Neon producción ni promover datos sin autorización expresa.
- No borrar ni reemplazar productos, imágenes, usuarios, registros o configuración existentes durante QA.
- La validación CI estática no equivale a pruebas E2E en navegador.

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
| Operaciones comerciales | Funciones PostgreSQL transaccionales para registrar ventas y recibir compras |
| Analítica externa | GA4 y Meta Pixel configurables, sujetos a consentimiento explícito |
| Movimiento | `assets/motion.js` + GSAP |
| Automatización | GitHub Actions para validaciones estáticas |

El frontend actual es **HTML, CSS y JavaScript nativo**, sin React, TypeScript, Vite, npm ni paso de compilación. No se debe documentar ni tratar como una aplicación React/Vite.

## Funciones existentes

### Tienda
- Portada editorial Dreamy/Coquette con cielo, nubes, joyería ilustrada y animaciones.
- Navegación por categorías, catálogo, búsqueda y detalle de producto.
- Disponibilidad inmediata independiente del catálogo general.
- Colecciones, promociones e imágenes de producto.
- Carrito lateral y envío de solicitudes a WhatsApp.
- No hay pasarela de pago ni checkout transaccional en esta etapa.

### LAU'S STUDIO
- Dashboard e indicadores de visitas e intención de compra.
- Catálogo: productos, categorías, precios, fotografías, carga CSV y herramientas de importación.
- Pedidos/solicitudes recibidas por WhatsApp (no equivalen a ventas pagadas).
- Reseñas.
- Analítica.
- Inventario y movimientos.
- Promociones.
- Colecciones y catálogos.
- Informes y generación de catálogo PDF.
- Configuración de tienda.

## Entorno de datos de validación

La configuración actual de `assets/config.js` apunta al proyecto Neon `dawn-cherry-24723488`, rama QA `br-broad-block-bc99rqv7`. La rama Neon `main` no se debe tocar en esta etapa.

- Neon Data API y Neon Auth son los servicios de datos e identidad.
- El rol anónimo solo debe consultar datos públicos autorizados por RLS.
- Las operaciones administrativas deben validar identidad y perfil administrador.
- La función `lausimgupload` solo emite URLs firmadas para carga de archivos; no es una API de negocio.
- Las migraciones `0006` a `0011` amplían el esquema de QA sin eliminar registros anteriores.\n- No reintroducir la función eliminada `lausapi` ni crear un segundo sistema de autenticación o acceso a datos.

## Ejecución local

Desde la carpeta raíz del repositorio:

```powershell
py -m http.server 5173
```

- Tienda: http://localhost:5173/
- Panel: http://localhost:5173/admin.html

## Documentación de continuidad

- [Arquitectura técnica](ARCHITECTURE.md)
- [Plan de trabajo y validación](ROADMAP.md)

## Nota sobre el diseño

La referencia de producto para la siguiente evolución es Jumpseller: claridad de navegación, jerarquía editorial, páginas de producto, microinteracciones, filtros y experiencia móvil. La implementación debe conservar la identidad visual y los contenidos de LAUS. Se tomarán patrones de interacción como referencia, no se copiarán código, recursos gráficos ni elementos protegidos de terceros.
