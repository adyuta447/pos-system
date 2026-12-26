import assert from "node:assert/strict";
import { test } from "node:test";

const { createApiClient, ApiError } = await import(new URL("./client.ts", import.meta.url));

// Adapter palsu: mengembalikan response tanpa jaringan, dan menolak status >= 400 seperti axios asli.
function fakeAdapter(status, data, seen = {}) {
  return async (config) => {
    seen.config = config;
    const response = { status, data, headers: {}, config, statusText: "" };
    if (status >= 400) {
      const err = new Error(`Request failed with status code ${status}`);
      err.isAxiosError = true;
      err.response = response;
      err.config = config;
      throw err;
    }
    return response;
  };
}

function client({ token = null, onUnauthorized = () => {} } = {}) {
  return createApiClient({ baseURL: "http://api.test", getToken: () => token, onUnauthorized });
}

test("memasang Bearer token", async () => {
  const seen = {};
  const api = client({ token: "abc" });
  await api.get("/x", { adapter: fakeAdapter(200, { data: 1 }, seen) });
  assert.equal(seen.config.headers.Authorization, "Bearer abc");
});

test("tanpa token tidak ada header Authorization", async () => {
  const seen = {};
  await client().get("/x", { adapter: fakeAdapter(200, { data: 1 }, seen) });
  assert.equal(seen.config.headers.Authorization, undefined);
});

test("onUnauthorized dipanggil untuk 401", async () => {
  let calls = 0;
  const api = client({ token: "abc", onUnauthorized: () => calls++ });
  await assert.rejects(
    api.get("/x", { adapter: fakeAdapter(401, { message: "Unauthenticated", data: null, status: 401 }) }),
    (err) => err instanceof ApiError && err.status === 401,
  );
  assert.equal(calls, 1);
});

test("pesan error dari envelope", async () => {
  const msg = "You do not have permission to perform this action";
  await assert.rejects(
    client().get("/x", { adapter: fakeAdapter(403, { message: msg, data: null, status: 403 }) }),
    (err) => err instanceof ApiError && err.status === 403 && err.message === msg,
  );
});

test("422 menyimpan fieldErrors", async () => {
  const body = { message: "Validation failed", data: { errors: { email: ["required"] } }, status: 422 };
  await assert.rejects(
    client().get("/x", { adapter: fakeAdapter(422, body) }),
    (err) => err.fieldErrors?.email?.[0] === "required",
  );
});

test("422 membaca errors di level atas", async () => {
  const body = { message: "Validation failed", data: null, status: 422, errors: { email: ["required"] } };
  await assert.rejects(
    client().get("/x", { adapter: fakeAdapter(422, body) }),
    (err) => err.fieldErrors?.email?.[0] === "required",
  );
});

test("tanpa response memakai pesan koneksi", async () => {
  const adapter = async () => {
    const err = new Error("Network Error");
    err.isAxiosError = true;
    throw err;
  };
  await assert.rejects(client().get("/x", { adapter }), (err) => err.message === "Tidak dapat terhubung ke server.");
});

test("isSessionInvalid: 401 dan 403 mengakhiri sesi, galat lain tidak", async () => {
  const { isSessionInvalid } = await import(new URL("./client.ts", import.meta.url));
  assert.equal(isSessionInvalid(new ApiError("x", 401)), true);
  assert.equal(isSessionInvalid(new ApiError("Account, UMKM, or branch is inactive", 403)), true);
  assert.equal(isSessionInvalid(new ApiError("x", 500)), false);
  assert.equal(isSessionInvalid(new ApiError("Tidak dapat terhubung ke server.", 0)), false);
  assert.equal(isSessionInvalid(new Error("x")), false);
});
