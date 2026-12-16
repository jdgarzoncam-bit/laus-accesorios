import test from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";

const read = file => fs.readFileSync(path.join(process.cwd(), file), "utf8");
const admin = read("assets/admin.js");
const storefront = read("assets/storefront.js");
const adminHtml = read("admin.html");
const storeHtml = read("index.html");
const migration = read("db/migrations/0012_commerce_integrity_and_purchase_orders.sql");
const purchaseEditMigration = read("db/migrations/0013_edit_draft_purchase_orders.sql");
const stockPageMigration = read("db/migrations/0014_paginated_public_stock.sql");
const inventoryMigration = read("db/migrations/0015_atomic_inventory_and_variants.sql");
const leadStateMigration = read("db/migrations/0016_public_lead_status_server_owned.sql");
const salePublicationMigration = read("db/migrations/0017_sale_requires_published_products.sql");
const signer = read("backend/functions/image-signer/index.mjs");
const motion = read("assets/motion.js");
const adminCss = read("assets/admin.css");
const fixedMotion = motion;

test("public requests cannot set private order, payment or assignment fields", () => {
  assert.match(migration, /REVOKE INSERT ON public\.whatsapp_leads FROM PUBLIC, anonymous/i);
  assert.match(migration, /GRANT INSERT \(session_key, items, total_cop, status, whatsapp_url, coupon_id, coupon_code, discount_cop\)/i);
  assert.match(leadStateMigration, /REVOKE INSERT \(status\) ON public\.whatsapp_leads FROM anonymous/i);
  assert.doesNotMatch(storefront, /status:"pending"/);
  assert.doesNotMatch(migration, /GRANT INSERT ON public\.whatsapp_leads TO anonymous/i);
  assert.match(migration, /REVOKE INSERT ON public\.abandoned_carts FROM PUBLIC, anonymous/i);
  assert.match(migration, /GRANT INSERT \(session_key, items, total_cop, customer_name, customer_email, customer_phone, contact_consent\)/i);
  assert.match(migration, /REVOKE INSERT ON public\.catalog_events FROM PUBLIC, anonymous/i);
});

test("sales are recalculated from trusted products, promotions, coupons and locked inventory", () => {
  assert.match(migration, /CREATE OR REPLACE FUNCTION public\.register_sale_from_lead/i);
  assert.match(migration, /FROM public\.products p WHERE p\.id=v_product_id/i);
  assert.match(migration, /JOIN public\.promotions pr ON pr\.id=pp\.promotion_id/i);
  assert.match(migration, /FROM public\.coupons c/i);
  assert.match(migration, /FOR UPDATE/i);
  assert.match(migration, /source_lead_id=p_lead_id/i);
  assert.match(migration, /v_lead\.items=v_canonical_items|items=v_canonical_items/i);
  assert.match(migration, /v_stock<v_stock_check\.quantity/i);
  assert.match(migration, /SECURITY DEFINER[\s\S]*?SET search_path = pg_catalog, public/i);
});

test("purchase order creation is one atomic RPC, not two client-side inserts", () => {
  assert.match(admin, /db\.rpc\(recordId\?"update_purchase_order_draft":"create_purchase_order"/);
  assert.doesNotMatch(admin, /db\.from\("purchase_orders"\)\.insert/);
  assert.doesNotMatch(admin, /db\.from\("purchase_order_items"\)\.insert/);
  assert.match(migration, /CREATE OR REPLACE FUNCTION public\.create_purchase_order/i);
  assert.match(migration, /jsonb_array_length\(p_items\) NOT BETWEEN 1 AND 50/i);
  assert.match(migration, /INSERT INTO public\.purchase_order_items/i);
});

test("purchase receipt and sale snapshots preserve variant-level inventory", () => {
  assert.match(migration, /ADD COLUMN IF NOT EXISTS variant_id uuid REFERENCES public\.product_variants/i);
  assert.match(migration, /ADD COLUMN IF NOT EXISTS variant_label text NOT NULL DEFAULT ''/);
  assert.match(migration, /v_item\.variant_id/i);
  assert.match(migration, /variant_id IS NOT DISTINCT FROM v_variant_id/i);
  assert.match(admin, /data-purchase-variant/);
  assert.match(admin, /product_variants\(\*\)/);
  assert.match(admin, /product_variants\(label\)/);
  assert.match(admin, /data-send-purchase/);
  assert.match(migration, /v_order\.status NOT IN \('sent','partially_received'\)/);
});

test("inventory is not reduced until an explicitly confirmed sale", () => {
  assert.match(admin, /data-register-sale/);
  assert.match(admin, /db\.rpc\("register_sale_from_lead"/);
  assert.match(migration, /IF NOT public\.is_laus_admin\(\) THEN/);
  assert.match(migration, /v_lead\.order_status NOT IN \('confirmed','paid','preparing','shipped','delivered'\)/);
  assert.match(migration, /UPDATE public\.inventory SET quantity_on_hand=quantity_on_hand-v_quantity/);
});

test("image upload enforces authentication, product ownership, MIME and 8 MB limit", () => {
  assert.match(signer, /authorization\.startsWith\("Bearer "\)/);
  assert.match(signer, /admin_profiles\?select=user_id/);
  assert.match(signer, /products\?id=eq\./);
  assert.match(signer, /image\/jpeg/);
  assert.match(signer, /image\/avif/);
  assert.match(signer, /8 \* 1024 \* 1024/);
});

test("abandoned-cart contact is consent-gated", () => {
  assert.match(storeHtml, /name="contact_consent"/);
  assert.match(storefront, /contact_consent:consent/);
  assert.match(storefront, /consent\?String\(d\.get\("customer_email"\)/);
  assert.match(storefront, /contact_consent/);
});

test("external analytics is gated by explicit preference", () => {
  assert.match(storeHtml, /id="analytics-accept"/);
  assert.match(storeHtml, /id="analytics-reject"/);
  assert.match(storefront, /configureExternalAnalytics/);
  assert.match(storefront, /analytics-consent/);
});

test("admin and storefront remain within the approved design and motion scope", () => {
  assert.match(adminHtml, /id="sales"/);
  assert.match(adminHtml, /id="purchase-lines"/);
  assert.match(adminHtml, /data-purchase-variant/);
  assert.match(motion, /\.shell \.metric/);
  assert.doesNotMatch(motion, /\.product-card|\.hero-editorial|\.benefits span/);
  assert.match(read("assets/admin.css"), /safe-area-inset-bottom/);
  assert.match(read("assets/storefront.css"), /overflow-x:clip/);
});

test("catalog PDF, QR, SEO and WhatsApp checkout remain present", () => {
  assert.match(admin, /function createCatalogPDF/);
  assert.match(admin, /i\+=6/);
  assert.match(adminHtml, /id="export-catalog-qr"/);
  assert.match(storeHtml, /application\/ld\+json/);
  assert.match(storeHtml, /property="og:title"/);
  assert.match(storefront, /https:\/\/wa\.me\//);
});

test("draft purchase orders can be edited atomically, but sent orders cannot", () => {
  assert.match(admin, /db\.rpc\(recordId\?"update_purchase_order_draft":"create_purchase_order"/);
  assert.match(admin, /data-edit-purchase/);
  assert.match(purchaseEditMigration, /IF v_order\.status<>'draft' THEN RAISE EXCEPTION/);
  assert.match(purchaseEditMigration, /DELETE FROM public\.purchase_order_items WHERE purchase_order_id=p_purchase_order_id/);
  assert.match(purchaseEditMigration, /REVOKE ALL ON FUNCTION public\.update_purchase_order_draft/);
  assert.match(purchaseEditMigration, /GRANT EXECUTE ON FUNCTION public\.update_purchase_order_draft[\s\S]*TO authenticated/);
});

test("coupons support edit and update without resetting redemption history", () => {
  assert.match(admin, /data-coupon-edit/);
  assert.match(admin, /db\.from\("coupons"\)\.update\(payload\)/);
  assert.match(adminHtml, /id="cancel-coupon-edit"/);
});

test("reports include date filters, product/category breakdown, margin and CSV export", () => {
  assert.match(adminHtml, /id="report-start"/);
  assert.match(adminHtml, /id="report-end"/);
  assert.match(adminHtml, /id="report-products"/);
  assert.match(adminHtml, /id="report-categories"/);
  assert.match(adminHtml, /id="report-conversion"/);
  assert.match(admin, /function renderReports/);
  assert.match(admin, /laus-informe-ventas-/);
});

test("abandoned-cart contact links are only rendered after express consent", () => {
  assert.match(admin, /const cartContactAction=x=>{if\(!x\.contact_consent\)return ""/);
  assert.match(admin, /https:\/\/wa\.me\//);
  assert.match(admin, /mailto:/);
});

test("storefront and admin paginate all datasets beyond Neon Data API's 100-row cap", () => {
  assert.match(admin, /async function fetchAllRows/);
  assert.match(admin, /queryFactory\(\)\.range\(page\*pageSize/);
  assert.match(storefront, /async function fetchAllRows/);
  assert.match(storefront, /get_public_product_stock_page/);
  assert.match(storefront, /Array\.isArray\(value\)\)return value/);
  assert.match(stockPageMigration, /LIMIT LEAST\(GREATEST\(COALESCE\(p_limit,100\),1\),100\)/);
  assert.match(stockPageMigration, /OFFSET GREATEST\(COALESCE\(p_offset,0\),0\)/);
});

test("inventory adjustments are atomic, audited and cannot make stock negative", () => {
  assert.match(inventoryMigration, /CREATE OR REPLACE FUNCTION public\.adjust_inventory/);
  assert.match(inventoryMigration, /FOR UPDATE/);
  assert.match(inventoryMigration, /IF v_next<0 THEN RAISE EXCEPTION/);
  assert.match(inventoryMigration, /INSERT INTO public\.inventory_movements/);
  assert.match(admin, /db\.rpc\("adjust_inventory"/);
  assert.doesNotMatch(admin, /db\.from\("inventory"\)\.update\(\{quantity_on_hand/);
  assert.match(admin, /function renderInventoryMovements/);
});

test("product variants are managed without deleting historical stock references", () => {
  assert.match(inventoryMigration, /CREATE OR REPLACE FUNCTION public\.sync_product_variants/);
  assert.match(inventoryMigration, /SET is_active=false/);
  assert.match(inventoryMigration, /id=ANY\(v_seen\)/);
  assert.match(admin, /db\.rpc\("sync_product_variants"/);
  assert.match(admin, /data-edit-product/);
  assert.match(adminHtml, /id="product-variant-list"/);
  assert.match(adminHtml, /id="inventory-variant"/);
});

test("customer profiles expose purchase history with variant, payment and status context", () => {
  assert.match(admin, /class="customer-history"/);
  assert.match(admin, /v\.sale_items\|\|\[\]/);
  assert.match(admin, /payment_status/);
  assert.match(admin, /data-customer-edit/);
});

test("a WhatsApp request cannot become a sale if its product is unpublished", () => {
  assert.match(salePublicationMigration, /v_product\.status<>'published'/);
  assert.match(salePublicationMigration, /El producto ya no está publicado/);
});

test("dashboard count-up parses numeric digits and remains scoped to statistics", () => {
  assert.ok(fixedMotion.includes("raw.replace(/[^0-9-]/g,\"\")"));
  assert.equal(Number("$25.000".replace(/[^0-9-]/g,"")), 25000);
  assert.match(fixedMotion, /\.shell \.metric/);
  assert.doesNotMatch(fixedMotion, /querySelectorAll\(["']\.hero|querySelectorAll\(["']\.product-card/);
});

test("Instagram product image export is wired and uses the official brand assets", () => {
  assert.match(admin, /data-social-image/);
  assert.match(admin, /\[data-social-image\]/);
  assert.match(admin, /function downloadProductSocial\(p\)/);
  assert.match(admin, /image\.crossOrigin="anonymous"/);
  assert.match(admin, /c\.width=1080;c\.height=1350/);
  assert.match(admin, /laus-instagram\.png/);
  assert.match(admin, /laus-logo\.svg/);
  assert.match(admin, /site\.replace\(\/\^https\?:\\\/\\\/\//);
});

test("PDF catalog export groups published products and paginates the catalog", () => {
  assert.match(admin, /async function createCatalogPDF\(\)/);
  assert.match(admin, /p\.status==="published"/);
  assert.match(admin, /const appendPages=.*i\+=6/);
  assert.match(admin, /group\.title/);
  assert.match(admin, /group\.label/);
  assert.match(admin, /@page\{size:A4 portrait/);
  assert.match(admin, /window\.print\(\)/);
});

test("admin navigation uses the agreed blush/rose visual identity", () => {
  assert.match(adminCss, /\.rail\{background:linear-gradient\(160deg,#d9a5b1,#b97889\)/);
  assert.match(adminCss, /\.nav\.active,.nav:hover\{background:#a9687d/);
  assert.match(adminCss, /\.metric\.blue\{background:linear-gradient/);
  assert.match(adminCss, /\.metric\.gold\{background:linear-gradient/);
  assert.match(adminCss, /\.quick\{background:#fff4f6;color:#a9687d/);
});

test("customer timeline combines WhatsApp requests, sales, payment and shipping history", () => {
  assert.match(admin, /customerLeads=\(window\.LAUS_LEADS\|\|\[\]\)/);
  assert.match(admin, /v\.order_status/);
  assert.match(admin, /v\.tracking_number/);
  assert.match(admin, /v\.shipping_carrier/);
  assert.match(admin, /v\.payment_reference/);
  assert.match(admin, /saleLabels=\{confirmed:"Venta confirmada",cancelled:"Venta cancelada",refunded:"Reembolsada"\}/);
  assert.ok(admin.indexOf("window.LAUS_LEADS=leads.data||[];") < admin.indexOf("renderCommerceModules();"));
});
