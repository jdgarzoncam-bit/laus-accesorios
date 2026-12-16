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

  // Search and sorting must update the visible catalog without page errors.
  await page.locator("#search").fill("__LAUS_E2E_NO_MATCH__");
  await page.locator("#empty").waitFor({ state: "visible", timeout: 5000 });
  await page.locator("#search").fill("");
  await page.locator("#sort-products").selectOption({ index: 1 });

  // Open an available product and add it to the bag.
  let selectedCard = null;
  for (let i = 0; i < await cards.count(); i++) {
    const card = cards.nth(i);
    const stockText = (await card.locator(".stock").textContent()) || "";
    if (stockText.includes("Disponible") && !stockText.includes("Agotado")) {
      selectedCard = card;
      break;
    }
  }
  assert.ok(selectedCard, "QA necesita al menos un producto con existencias para probar la bolsita.");
  await selectedCard.locator("h3").click();
  await page.locator("#modal-add").waitFor({ state: "visible", timeout: 5000 });
  const modalButton = page.locator("#modal-add");
  assert.match((await modalButton.textContent()) || "", /Agregar/i);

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
