import { chromium } from "playwright";
import assert from "node:assert/strict";

const baseUrl = process.env.LAUS_SITE_URL || "https://jdgarzoncam-bit.github.io/laus-accesorios/";
const browser = await chromium.launch({ headless: true });
const errors = [];

try {
  const page = await browser.newPage({ viewport: { width: 1440, height: 1000 } });
  page.on("pageerror", error => errors.push(error.message));

  // Avoid creating analytics rows while exercising the public UI.
  await page.route("**/catalog_events**", async route => {
    if (route.request().method() === "POST") {
      return route.fulfill({ status: 201, contentType: "application/json", body: "[]" });
    }
    return route.continue();
  });

  await page.goto(baseUrl, { waitUntil: "domcontentloaded", timeout: 60000 });
  await page.locator("#product-grid").waitFor({ state: "attached", timeout: 30000 });
  await page.waitForFunction(
    () => document.querySelectorAll("#product-grid .product-card").length > 0,
    null,
    { timeout: 45000 }
  );

  const cards = page.locator("#product-grid .product-card");
  assert.ok(await cards.count() > 0, "El catálogo público debe mostrar productos reales de Neon QA.");

  // Verify every public product image loads and remains canvas-readable for Instagram exports.
  const productImages = page.locator("#product-grid .product-card img");
  const imageCount = await productImages.count();
  assert.ok(imageCount > 0, "El catálogo debe mostrar fotografías de producto.");
  for (let index = 0; index < imageCount; index++) {
    const productImage = productImages.nth(index);
    await productImage.evaluate(img => { img.loading = "eager"; });
    await productImage.scrollIntoViewIfNeeded();
    const imageCheck = await productImage.evaluate(async img => {
      if (!img.complete) {
        await new Promise(resolve => {
          img.addEventListener("load", resolve, { once: true });
          img.addEventListener("error", resolve, { once: true });
          setTimeout(resolve, 20000);
        });
      }
      if (!img.naturalWidth) return { loaded: false, canvasReadable: false, src: img.currentSrc || img.src, complete: img.complete };
      const probe = new Image();
      probe.crossOrigin = "anonymous";
      probe.src = img.currentSrc || img.src;
      try {
        await new Promise((resolve, reject) => { probe.onload = resolve; probe.onerror = reject; });
        const canvas = document.createElement("canvas");
        canvas.width = canvas.height = 2;
        canvas.getContext("2d").drawImage(probe, 0, 0, 2, 2);
        canvas.toDataURL("image/png");
        return { loaded: true, canvasReadable: true, src: probe.src };
      } catch (error) {
        return { loaded: true, canvasReadable: false, reason: String(error), src: probe.src };
      }
    });
    assert.ok(imageCheck.loaded, "La fotografía " + (index + 1) + " debe cargar: " + JSON.stringify(imageCheck));
    assert.ok(imageCheck.canvasReadable, "Object Storage debe permitir CORS para exportar cada fotografía a Instagram: " + JSON.stringify(imageCheck));
  }

  // Search and sorting must update the visible catalog without page errors.
  await page.locator("#search").fill("__LAUS_E2E_NO_MATCH__");
  await page.locator("#empty").waitFor({ state: "visible", timeout: 5000 });
  await page.locator("#search").fill("");
  await page.locator("#sort-products").selectOption({ index: 1 });

  // Open an available product and add it to the bag.
  let modalButton = null;
  for (let i = 0; i < await cards.count(); i++) {
    await cards.nth(i).locator("h3").click();
    await page.locator("#modal-add").waitFor({ state: "visible", timeout: 5000 });
    const candidate = page.locator("#modal-add");
    if (/Agregar/i.test((await candidate.textContent()) || "")) {
      modalButton = candidate;
      break;
    }
    await page.evaluate(() => { const overlay = document.querySelector("#overlay"); if (overlay) overlay.hidden = true; });
  }
  assert.ok(modalButton, "QA necesita al menos un producto con existencias para probar la bolsita.");

  const availableVariant = page.locator("#product-variant option:not([disabled])").first();
  if (await availableVariant.count()) {
    await page.locator("#product-variant").selectOption(await availableVariant.getAttribute("value"));
  }
  await modalButton.click();
  await page.waitForFunction(() => document.querySelector("#cart-count")?.textContent === "1");
  await page.locator("#cart-drawer.open").waitFor({ state: "visible", timeout: 5000 });

  // The cart must survive a refresh and allow removal without creating an order.
  await page.reload({ waitUntil: "domcontentloaded" });
  await page.waitForFunction(() => document.querySelector("#cart-count")?.textContent === "1", null, { timeout: 30000 });
  await page.locator("#open-cart").click();
  await page.locator("[data-remove]").first().click();
  await page.waitForFunction(() => document.querySelector("#cart-count")?.textContent === "0");

  // Test viewport fit on desktop, tablet and phone.
  for (const viewport of [
    { width: 1440, height: 900 },
    { width: 768, height: 1024 },
    { width: 390, height: 844 }
  ]) {
    await page.setViewportSize(viewport);
    const dimensions = await page.evaluate(() => ({
      width: window.innerWidth,
      scrollWidth: document.documentElement.scrollWidth
    }));
    assert.ok(
      dimensions.scrollWidth <= dimensions.width + 1,
      "La tienda presenta desbordamiento horizontal en " + viewport.width + "px: " + JSON.stringify(dimensions)
    );
  }

  // The admin route must present the protected Neon Auth gate, without attempting a login.
  const adminUrl = new URL("admin.html", baseUrl).toString();
  await page.goto(adminUrl, { waitUntil: "domcontentloaded", timeout: 60000 });
  await page.locator("#admin-login").waitFor({ state: "visible", timeout: 30000 });
  assert.ok(await page.locator("#admin-auth-gate").isVisible(), "El panel debe quedar detrás de la puerta de autenticación.");
  const adminGateState = await page.locator(".shell").evaluate(node => ({
    visibility: getComputedStyle(node).visibility,
    inert: node.hasAttribute("inert"),
    ariaHidden: node.getAttribute("aria-hidden"),
    authorized: document.body.classList.contains("admin-authorized")
  }));
  assert.equal(adminGateState.visibility, "hidden", "El panel no debe mostrarse detrás de la pantalla de acceso.");
  assert.equal(adminGateState.inert, true, "El panel debe permanecer inerte hasta validar la cuenta administrativa.");
  assert.equal(adminGateState.ariaHidden, "true", "El panel debe permanecer oculto para tecnologías de asistencia.");
  assert.equal(adminGateState.authorized, false, "No debe existir autorización administrativa sin sesión.");
  
  // A valid Neon session without an admin profile must still be rejected.
  await page.route("**/assets/neon-client.js", route => route.fulfill({
    status: 200,
    contentType: "application/javascript",
    body: `window.LAUS_NEON_READY = Promise.resolve({ auth: { getSession: async () => ({ data: { user: { id: "non-admin-user" } } }), signOut: async () => {} } }); window.LAUS_REQUIRE_ADMIN_PROFILE = async () => { throw new Error("admin_required"); };`
  }));
  await page.reload({ waitUntil: "domcontentloaded" });
  await page.locator("#auth-error").waitFor({ state: "visible", timeout: 10000 });
  await page.waitForFunction(
    () => document.querySelector("#auth-error")?.textContent.includes("no tiene permisos administrativos"),
    null,
    { timeout: 10000 }
  );
  const nonAdminGateState = await page.locator(".shell").evaluate(node => ({
    visibility: getComputedStyle(node).visibility,
    inert: node.hasAttribute("inert"),
    authorized: document.body.classList.contains("admin-authorized")
  }));
  assert.equal(nonAdminGateState.visibility, "hidden", "Una sesión sin perfil admin no debe revelar el panel.");
  assert.equal(nonAdminGateState.inert, true, "Una sesión sin perfil admin no debe activar el panel.");
  assert.equal(nonAdminGateState.authorized, false, "Una sesión sin perfil admin no debe obtener autorización.");


  await page.setViewportSize({ width: 390, height: 844 });
  const adminDimensions = await page.evaluate(() => ({
    width: window.innerWidth,
    scrollWidth: document.documentElement.scrollWidth
  }));
  assert.ok(
    adminDimensions.scrollWidth <= adminDimensions.width + 1,
    "El panel presenta desbordamiento horizontal en móvil: " + JSON.stringify(adminDimensions)
  );

  assert.deepEqual(errors, [], "No deben existir errores JavaScript no controlados: " + errors.join(" | "));
  console.log("LAUS browser E2E: OK — catálogo, búsqueda, ordenamiento, ficha, bolsita persistente, eliminación, responsive y puerta de acceso administrativo.");
} finally {
  await browser.close();
}
