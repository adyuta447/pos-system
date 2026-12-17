import assert from "node:assert/strict";
import { test } from "node:test";

const { decodeJwtPayload, shouldRefreshToken } = await import(new URL("./token.ts", import.meta.url));

const b64 = (value) => Buffer.from(JSON.stringify(value)).toString("base64url");
const jwt = (payload) => `${b64({ alg: "HS256", typ: "JWT" })}.${b64(payload)}.sig`;
const at = (exp, remaining) => (exp - remaining) * 1000;

test("decodeJwtPayload membaca klaim payload JWT", () => {
  const payload = { sub: "u-1", role: "owner", iat: 1000, exp: 2000, name: "Budi" };
  assert.deepEqual(decodeJwtPayload(jwt(payload)), payload);
});

test("decodeJwtPayload menolak token rusak atau bukan objek", () => {
  assert.equal(decodeJwtPayload("demo"), null);
  assert.equal(decodeJwtPayload("abc.def"), null);
  assert.equal(decodeJwtPayload("a.!!!.c"), null);
  assert.equal(decodeJwtPayload(`a.${Buffer.from("bukan json").toString("base64url")}.c`), null);
  assert.equal(decodeJwtPayload(`a.${Buffer.from("[]").toString("base64url")}.c`), null);
  assert.equal(decodeJwtPayload(`a.${Buffer.from("null").toString("base64url")}.c`), null);
});

test("token berumur panjang di-refresh mulai sisa 5 menit", () => {
  const iat = 1_000_000;
  const exp = iat + 24 * 3600;
  const token = jwt({ iat, exp });
  assert.equal(shouldRefreshToken(token, at(exp, 301)), false);
  assert.equal(shouldRefreshToken(token, at(exp, 300)), true);
  assert.equal(shouldRefreshToken(token, at(exp, 60)), true);
});

test("token berumur pendek memakai setengah umur sebagai ambang", () => {
  const iat = 1000;
  const exp = iat + 240;
  const token = jwt({ iat, exp });
  assert.equal(shouldRefreshToken(token, at(exp, 121)), false);
  assert.equal(shouldRefreshToken(token, at(exp, 120)), true);
  assert.equal(shouldRefreshToken(token, at(exp, 60)), true);
});

test("token kedaluwarsa tidak di-refresh", () => {
  const token = jwt({ iat: 1000, exp: 2000 });
  assert.equal(shouldRefreshToken(token, at(2000, 0)), false);
  assert.equal(shouldRefreshToken(token, at(2000, -1)), false);
});

test("token demo, mock, rusak, dan klaim tidak lengkap tidak di-refresh", () => {
  const now = at(2000, 60);
  const bad = [
    "demo",
    "mock",
    "",
    "bukan-jwt",
    jwt({ exp: 2000 }),
    jwt({ iat: 1000 }),
    jwt({ iat: "1000", exp: 2000 }),
    jwt({ iat: 1000, exp: "2000" }),
    jwt({ iat: 2000, exp: 2000 }),
    jwt({ iat: 2000, exp: 1000 }),
  ];
  for (const token of bad) assert.equal(shouldRefreshToken(token, now), false, token);
});

test("shouldRefreshToken memakai Date.now bila now tidak diberikan", () => {
  const sec = Math.floor(Date.now() / 1000);
  assert.equal(shouldRefreshToken(jwt({ iat: sec - 3600, exp: sec + 60 })), true);
  assert.equal(shouldRefreshToken(jwt({ iat: sec - 3600, exp: sec + 3600 })), false);
});
