import test from "node:test";
import assert from "node:assert/strict";

delete process.env.LAUS_ALLOWED_ORIGINS;
const { default: signer } = await import("../backend/functions/image-signer/index.mjs?cors-tests");

const request = (method, headers = {}) => new Request("https://signer.example.test/", {
  method,
  headers
});

test("image signer allows the configured storefront origin and echoes it exactly", async () => {
  const response = await signer.fetch(request("OPTIONS", {
    origin: "https://jdgarzoncam-bit.github.io",
    "access-control-request-method": "POST",
    "access-control-request-headers": "authorization,content-type"
  }));

  assert.equal(response.status, 204);
  assert.equal(response.headers.get("access-control-allow-origin"), "https://jdgarzoncam-bit.github.io");
  assert.equal(response.headers.get("access-control-allow-methods"), "POST, OPTIONS");
  assert.equal(response.headers.get("vary"), "Origin");
  assert.equal(response.headers.get("access-control-allow-credentials"), null);
});

test("image signer rejects untrusted origins without reflecting them", async () => {
  const response = await signer.fetch(request("OPTIONS", {
    origin: "https://attacker.example",
    "access-control-request-method": "POST",
    "access-control-request-headers": "authorization,content-type"
  }));

  assert.equal(response.status, 403);
  assert.equal(response.headers.get("access-control-allow-origin"), null);
  assert.deepEqual(await response.json(), { error: "origin_not_allowed" });
});

test("image signer rejects unsupported preflight methods and headers", async () => {
  const wrongMethod = await signer.fetch(request("OPTIONS", {
    origin: "https://jdgarzoncam-bit.github.io",
    "access-control-request-method": "DELETE"
  }));
  const wrongHeader = await signer.fetch(request("OPTIONS", {
    origin: "https://jdgarzoncam-bit.github.io",
    "access-control-request-method": "POST",
    "access-control-request-headers": "authorization,x-unapproved-header"
  }));

  assert.equal(wrongMethod.status, 405);
  assert.equal(wrongHeader.status, 400);
});

test("image signer keeps authentication mandatory and applies CORS only to trusted origins", async () => {
  const trusted = await signer.fetch(request("POST", {
    origin: "https://jdgarzoncam-bit.github.io"
  }));
  const untrusted = await signer.fetch(request("POST", {
    origin: "https://attacker.example"
  }));

  assert.equal(trusted.status, 401);
  assert.equal(trusted.headers.get("access-control-allow-origin"), "https://jdgarzoncam-bit.github.io");
  assert.equal(trusted.headers.get("x-content-type-options"), "nosniff");
  assert.equal(untrusted.status, 403);
  assert.equal(untrusted.headers.get("access-control-allow-origin"), null);
});
