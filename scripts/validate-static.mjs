import fs from "node:fs";
import path from "node:path";

const root = process.cwd();
const failures = [];
const htmlFiles = ["index.html", "admin.html"];
const cssFiles = ["assets/storefront.css", "assets/admin.css"];

function checkReference(owner, raw) {
  const value = raw.split(/[?#]/, 1)[0].trim();
  if (!value || value.startsWith("#") || /^(?:https?:|data:|mailto:|tel:|javascript:)/i.test(value)) return;
  const target = path.resolve(root, path.dirname(owner), decodeURIComponent(value));
  if (!fs.existsSync(target)) failures.push(owner + " -> recurso local inexistente: " + raw);
}

for (const file of htmlFiles) {
  const source = fs.readFileSync(path.join(root, file), "utf8");
  for (const match of source.matchAll(/\b(?:src|href)=["']([^"']+)["']/gi)) checkReference(file, match[1]);
}

for (const file of cssFiles) {
  const source = fs.readFileSync(path.join(root, file), "utf8");
  const opens = (source.match(/{/g) || []).length;
  const closes = (source.match(/}/g) || []).length;
  if (opens !== closes) failures.push(file + " -> llaves CSS desbalanceadas (" + opens + "/" + closes + ")");
  for (const match of source.matchAll(/url\(\s*["']?([^"')]+)["']?\s*\)/gi)) checkReference(file, match[1]);
}

for (const file of htmlFiles) {
  const source = fs.readFileSync(path.join(root, file), "utf8");
  const ids = [...source.matchAll(/\bid=["']([^"']+)["']/gi)].map(m => m[1]);
  const duplicates = ids.filter((id, i) => ids.indexOf(id) !== i);
  if (duplicates.length) failures.push(file + " -> IDs duplicados: " + [...new Set(duplicates)].join(", "));
}

const storefront = fs.readFileSync(path.join(root, "index.html"), "utf8");
for (const id of ["sort-products", "coupon-code", "apply-coupon", "cart-recovery-form", "analytics-consent", "analytics-accept", "analytics-reject", "checkout"]) {
  if (!storefront.includes('id="' + id + '"')) failures.push("index.html -> falta control requerido: " + id);
}
const admin = fs.readFileSync(path.join(root, "admin.html"), "utf8");
const adminJs = fs.readFileSync(path.join(root, "assets/admin.js"), "utf8");
const adminCss = fs.readFileSync(path.join(root, "assets/admin.css"), "utf8");
const motion = fs.readFileSync(path.join(root, "assets/motion.js"), "utf8");
if (admin.split("qrcodejs").length - 1 !== 1) failures.push("admin.html -> el generador QR debe cargarse una sola vez");
if (!admin.includes('id="sales"') || !admin.includes('data-view="sales"')) failures.push("admin.html -> falta la vista de ventas");
if (adminJs.includes('$("#sales")?.remove()')) failures.push("assets/admin.js -> no debe eliminar la vista de ventas que renderCommerceModules necesita");
if (!adminJs.includes('db.rpc(recordId?"update_purchase_order_draft":"create_purchase_order"')) failures.push("assets/admin.js -> la creación y edición de órdenes debe usar RPC transaccional");
const e2e = fs.readFileSync(path.join(root, "tests/e2e-public.mjs"), "utf8");
if (!e2e.includes("catalog_events") || !e2e.includes("route.fulfill")) failures.push("tests/e2e-public.mjs -> las pruebas deben interceptar analítica para no crear registros de prueba");
if (e2e.includes("whatsapp_leads") || e2e.includes("#checkout")) failures.push("tests/e2e-public.mjs -> las pruebas públicas no deben crear pedidos ni leads reales");

if (adminJs.includes('db.from("purchase_orders").insert') || adminJs.includes('db.from("purchase_order_items").insert')) failures.push("assets/admin.js -> no debe crear órdenes y detalles en operaciones separadas");
if (!adminJs.includes('db.rpc(recordId?"update_purchase_order_draft":"create_purchase_order"')) failures.push("assets/admin.js -> los borradores deben editarse con RPC transaccional");
if (!adminJs.includes("function renderReports") || !admin.includes('id="report-products"') || !admin.includes('id="report-categories"')) failures.push("LAU'S STUDIO -> faltan informes comerciales por producto y categoría");
if (!adminJs.includes("async function fetchAllRows") || !adminJs.includes("queryFactory().range")) failures.push("assets/admin.js -> falta paginación para superar el límite de 100 filas");
const storefrontJs = fs.readFileSync(path.join(root, "assets/storefront.js"), "utf8");
if (!storefrontJs.includes("get_public_product_stock_page") || !storefrontJs.includes("queryFactory().range")) failures.push("assets/storefront.js -> falta paginación de catálogo y existencias");
if (!adminJs.includes("data-coupon-edit")) failures.push("assets/admin.js -> falta la edición de cupones");

if (!adminCss.includes("overflow-x:auto") || !adminCss.includes("env(safe-area-inset-bottom)")) failures.push("assets/admin.css -> falta adaptación de navegación móvil");
const storefrontCss = fs.readFileSync(path.join(root, "assets/storefront.css"), "utf8");
if (!storefrontCss.includes("@media(min-width:641px) and (max-width:1000px)") || !storefrontCss.includes("overflow-x:clip")) failures.push("assets/storefront.css -> falta adaptación tablet y control de desbordamiento horizontal");
if (motion.includes(".product-card") || motion.includes(".hero-editorial") || motion.includes(".benefits span")) failures.push("assets/motion.js -> las animaciones deben limitarse a estadísticas administrativas");

for (const match of admin.matchAll(/data-view=["']([^"']+)["']/gi)) {
  if (!admin.includes('id="' + match[1] + '"')) failures.push("admin.html -> navegación sin vista: " + match[1]);
}
for (const id of ["sales", "customers", "suppliers", "purchases", "coupons", "orders", "catalog", "inventory", "promotions", "collections", "reports", "settings"]) {
  if (!admin.includes('id="' + id + '"')) failures.push("admin.html -> falta módulo: " + id);
}
for (const file of ["db/migrations/0006_commerce_operations.sql", "db/migrations/0007_coupon_tracking.sql", "db/migrations/0008_atomic_sales_and_receiving.sql", "db/migrations/0009_product_supplier_relation.sql", "db/migrations/0010_sale_cost_snapshots.sql", "db/migrations/0011_consent_gated_analytics.sql", "db/migrations/0012_commerce_integrity_and_purchase_orders.sql", "db/migrations/0013_edit_draft_purchase_orders.sql", "db/migrations/0014_paginated_public_stock.sql", "db/migrations/0015_atomic_inventory_and_variants.sql", "db/migrations/0016_public_lead_status_server_owned.sql", "db/migrations/0017_sale_requires_published_products.sql"]) {
  if (!fs.existsSync(path.join(root, file))) failures.push("Falta migración documentada: " + file);
}
for (const file of ["assets/storefront.js", "assets/admin.js", "assets/motion.js", "assets/config.js", "backend/functions/image-signer/index.mjs", "tests/commerce-contract.test.mjs", "tests/image-signer.test.mjs", "tests/e2e-public.mjs"]) {
  if (!fs.existsSync(path.join(root, file))) failures.push("Falta archivo requerido: " + file);
}

if (failures.length) {
  console.error("Validación estática LAU'S: FALLÓ");
  for (const failure of failures) console.error(" - " + failure);
  process.exit(1);
}
console.log("Validación estática LAU'S: OK (rutas HTML/CSS, llaves CSS e IDs únicos).");
