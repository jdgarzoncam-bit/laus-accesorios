import test from "node:test";
import assert from "node:assert/strict";
import handler from "../backend/functions/image-signer/index.mjs";

test("image signer permits preflight from the published LAUS origin", async () => {
  const response = await handler.fetch(new Request("https://function.example/", {
    method: "OPTIONS",
    headers: { origin: "https://jdgarzoncam-bit.github.io" }
  }));
  assert.equal(response.status, 204);
  assert.equal(response.headers.get("access-control-allow-origin"), "https://jdgarzoncam-bit.github.io");
  assert.equal(response.headers.get("vary"), "Origin");
});

test("image signer rejects preflight from an untrusted origin", async () => {
  const response = await handler.fetch(new Request("https://function.example/", {
    method: "OPTIONS",
    headers: { origin: "https://untrusted.example" }
  }));
  assert.equal(response.status, 403);
  assert.equal(response.headers.get("access-control-allow-origin"), null);
});

test("image signer rejects untrusted POST origins before processing credentials", async () => {
  const response = await handler.fetch(new Request("https://function.example/", {
    method: "POST",
    headers: { origin: "https://untrusted.example" }
  }));
  assert.equal(response.status, 403);
  assert.deepEqual(await response.json(), { error: "origin_not_allowed" });
});

test("image signer keeps authenticated browser requests behind the token check", async () => {
  const response = await handler.fetch(new Request("https://function.example/", {
    method: "POST",
    headers: { origin: "https://jdgarzoncam-bit.github.io" }
  }));
  assert.equal(response.status, 401);
  assert.equal(response.headers.get("access-control-allow-origin"), "https://jdgarzoncam-bit.github.io");
});

test("image signer supports local development origins without wildcard CORS", async () => {
  const response = await handler.fetch(new Request("https://function.example/", {
    method: "POST",
    headers: { origin: "http://localhost:8000" }
  }));
  assert.equal(response.status, 401);
  assert.equal(response.headers.get("access-control-allow-origin"), "http://localhost:8000");
});
