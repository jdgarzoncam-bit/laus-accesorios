import test from "node:test";
import assert from "node:assert/strict";
import { requireAdminProfile } from "../assets/admin-auth-guard.js";

function makeDb(result) {
  const calls = [];
  const db = {
    from(table) {
      calls.push(["from", table]);
      return {
        select(columns) {
          calls.push(["select", columns]);
          return {
            eq(column, value) {
              calls.push(["eq", column, value]);
              return {
                maybeSingle: async () => result
              };
            }
          };
        }
      };
    }
  };
  return { db, calls };
}

test("denies requests without a signed-in user", async () => {
  const { db } = makeDb({ data: null, error: null });
  await assert.rejects(() => requireAdminProfile(db, null), { message: "login_required" });
});

test("denies authenticated users without an admin profile", async () => {
  const { db } = makeDb({ data: null, error: null });
  await assert.rejects(() => requireAdminProfile(db, { id: "user-2" }), { message: "admin_required" });
});

test("denies profiles with a non-admin role", async () => {
  const { db } = makeDb({ data: { user_id: "user-2", role: "staff" }, error: null });
  await assert.rejects(() => requireAdminProfile(db, { id: "user-2" }), { message: "admin_required" });
});

test("requires the profile to belong to the exact authenticated user", async () => {
  const { db } = makeDb({ data: { user_id: "other-user", role: "admin" }, error: null });
  await assert.rejects(() => requireAdminProfile(db, { id: "user-2" }), { message: "admin_required" });
});

test("allows only a matching admin profile and queries by authenticated user id", async () => {
  const profile = { user_id: "user-1", role: "admin" };
  const { db, calls } = makeDb({ data: profile, error: null });
  assert.deepEqual(await requireAdminProfile(db, { id: "user-1" }), profile);
  assert.deepEqual(calls, [
    ["from", "admin_profiles"],
    ["select", "user_id,role"],
    ["eq", "user_id", "user-1"]
  ]);
});

test("propagates profile lookup errors instead of granting access", async () => {
  const { db } = makeDb({ data: null, error: new Error("profile lookup failed") });
  await assert.rejects(() => requireAdminProfile(db, { id: "user-1" }), { message: "profile lookup failed" });
});
