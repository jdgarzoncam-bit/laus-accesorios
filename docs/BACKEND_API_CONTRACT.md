# LAU'S Accesorios — contrato de datos Neon (QA)

## Servicios

- Neon Data API: `https://ep-purple-dream-bceofn8m.apirest.c-16.us-east-1.aws.neon.tech/neondb/rest/v1`
- Neon Auth: `https://ep-purple-dream-bceofn8m.neonauth.c-16.us-east-1.aws.neon.tech/neondb/auth`
- Neon Object Storage bucket: `laus-product-images` (public_read)
- Firmador de imágenes: `https://br-broad-block-bc99rqv7-lausimgupload.compute.c-16.us-east-1.aws.neon.tech/`

## Lecturas públicas

- `products`: solo productos publicados.
- `categories`: categorías visibles.
- `product_images`: claves de imágenes para construir la URL pública del bucket.
- `product_variants`, `inventory`: opciones y existencias.
- `promotions`, `product_promotions`: reglas y productos participantes.
- `collections`, `collection_products`: colecciones visibles.
- `store_settings`: datos públicos de la tienda.
- `catalog_events`: inserción anónima limitada a los tipos permitidos.

## Operaciones administrativas

El cliente oficial `@neon/neon-js` envía el JWT de Neon Auth a Data API. PostgreSQL RLS permite escrituras únicamente a usuarios presentes en `admin_profiles`.

- Productos: `products` y `categories`.
- Imágenes: `product_images` después de completar la carga a Object Storage.
- Existencias: `inventory` y `inventory_movements`.
- Descuentos: `promotions` y `product_promotions`.
- Colecciones: `collections` y `collection_products`.
- Configuración: `store_settings`.

## Carga segura de imágenes

El navegador envía al firmador un JWT de Neon Auth, UUID del producto, MIME type y tamaño. El firmador consulta `admin_profiles` y verifica que el producto exista. Si está autorizado, devuelve una URL PUT firmada con expiración de cinco minutos. El navegador sube directamente el archivo a Neon Object Storage y guarda `bucket_name` y `object_key` en `product_images`.

Tipos permitidos: JPEG, PNG, WebP y AVIF. Tamaño máximo: 8 MiB. No exponer claves S3 ni credenciales de Neon en el frontend.

## No incluido

- Checkout, pagos, órdenes o compras en línea.
- Registro de ventas desde la página.
- API general de negocio personalizada.
- Rutas heredadas `/api/*`.

## Entorno

QA: proyecto `dawn-cherry-24723488`, rama `br-broad-block-bc99rqv7`, región `aws-us-east-1`. CORS Data API está limitado a localhost:5173 y localhost:8000 hasta conocer el dominio final de publicación.


## Funciones transaccionales y paginación (migraciones 0012–0015)

- `create_purchase_order(p_supplier_id, p_notes, p_expected_at, p_items)`: crea cabecera y líneas de compra en una sola transacción; máximo 50 líneas; valida proveedor, producto, variante, cantidad y costo.
- `update_purchase_order_draft(p_purchase_order_id, p_supplier_id, p_notes, p_expected_at, p_items)`: reemplaza las líneas únicamente si la orden sigue en `draft`; no elimina órdenes ni variantes históricas.
- `receive_purchase_order(p_purchase_order_id)`: solo acepta órdenes `sent` o `partially_received`; actualiza inventario y movimientos en una transacción.
- `adjust_inventory(p_product_id, p_variant_id, p_quantity_delta, p_movement_type, p_note)`: crea/actualiza existencias con bloqueo, evita cantidades negativas y registra el movimiento en la misma transacción.
- `sync_product_variants(p_product_id, p_variants)`: crea/actualiza variantes y desactiva las omitidas; no las elimina ni borra sus relaciones históricas.
- `register_sale_from_lead(p_lead_id)`: recalcula precios desde productos/promociones, valida cupones y existencias, registra snapshots de variante/costo y descuenta inventario de forma idempotente.
- `get_public_product_stock_page(p_offset, p_limit)`: devuelve existencias de productos publicados en páginas de máximo 100 filas.

## Permisos de inserción pública

El rol `anonymous` no tiene INSERT de tabla completa en `whatsapp_leads`, `abandoned_carts` ni `catalog_events`. Solo puede insertar las columnas necesarias para solicitudes públicas, carritos y eventos. No puede establecer estado de pedido, estado de pago, asignación administrativa, fechas de recuperación ni campos de gestión interna.

## Paginación

Las consultas administrativas y de tienda usan rangos de 100 filas, respetando el límite configurado de Neon Data API. El inventario público utiliza la función paginada `get_public_product_stock_page`; no depende de una respuesta truncada a 100 registros.


- Migración `0016_public_lead_status_server_owned.sql`: el rol anónimo ya no puede insertar la columna `whatsapp_leads.status`; PostgreSQL aplica el valor predeterminado `pending`. El storefront no envía el estado del flujo.

- Migración `0017_sale_requires_published_products.sql`: una solicitud de WhatsApp no puede convertirse en venta si el producto dejó de estar publicado.
