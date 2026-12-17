import assert from "node:assert/strict";
import { test } from "node:test";

const { createTokenRefresher } = await import(new URL("./session-refresh.ts", import.meta.url));

const b64 = (value) => Buffer.from(JSON.stringify(value)).toString("base64url");
const jwt = (iat, exp) => `${b64({ alg: "HS256", typ: "JWT" })}.${b64({ iat, exp })}.sig`;

const user = {
  id: "u-1",
  umkm_id: "m-1",
  branch_id: null,
  name: "Budi",
  email: "budi@x.id",
  role: "owner",
  is_active: true,
};

const nearToken = jwt(1000, 4600);
const freshToken = jwt(1000, 9000);
const NOW = (4600 - 60) * 1000;
const nearSession = { accessToken: nearToken, user };

test("request paralel berbagi satu refresh dan menyimpan token baru", async () => {
  let current = nearSession;
  const saved = [];
  let calls = 0;
  let finish;
  const pending = new Promise((resolve) => {
    finish = resolve;
  });
  const ensure = createTokenRefresher({
    getSession: () => current,
    saveSession: (session) => {
      current = session;
      saved.push(session);
    },
    refreshToken: async (token) => {
      calls++;
      assert.equal(token, nearToken);
      return pending;
    },
    now: () => NOW,
  });

  const first = ensure();
  const second = ensure();
  await Promise.resolve();
  assert.equal(calls, 1);

  finish(freshToken);
  await Promise.all([first, second]);

  assert.equal(calls, 1);
  assert.deepEqual(saved, [{ ...nearSession, accessToken: freshToken }]);
  await ensure();
  assert.equal(calls, 1);
});

test("token yang masih jauh dari kedaluwarsa tidak di-refresh", async () => {
  let calls = 0;
  const ensure = createTokenRefresher({
    getSession: () => ({ accessToken: freshToken, user }),
    saveSession: () => {
      throw new Error("tidak boleh menyimpan");
    },
    refreshToken: async () => {
      calls++;
      return nearToken;
    },
    now: () => NOW,
  });
  await ensure();
  assert.equal(calls, 0);
});

test("sesi yang berubah atau keluar saat refresh berjalan tidak ditimpa", async () => {
  for (const next of [{ accessToken: freshToken, user: { ...user, name: "Siti" } }, null]) {
    let current = nearSession;
    const saved = [];
    let finish;
    const ensure = createTokenRefresher({
      getSession: () => current,
      saveSession: (session) => saved.push(session),
      refreshToken: () =>
        new Promise((resolve) => {
          finish = resolve;
        }),
      now: () => NOW,
    });

    const running = ensure();
    await Promise.resolve();
    current = next;
    finish(jwt(1000, 9500));
    await running;
    assert.equal(saved.length, 0);
    assert.equal(current, next);
  }
});

test("error 401 dan 403 dari refresh dilempar ulang", async () => {
  for (const status of [401, 403]) {
    let saved = 0;
    const ensure = createTokenRefresher({
      getSession: () => nearSession,
      saveSession: () => saved++,
      refreshToken: async () => {
        throw Object.assign(new Error(`status ${status}`), { status });
      },
      now: () => NOW,
    });
    await assert.rejects(ensure(), (err) => err.status === status);
    assert.equal(saved, 0);
  }
});

test("error non-401/403 diabaikan dan refresh bisa dicoba lagi", async () => {
  for (const status of [500, 0, undefined]) {
    let calls = 0;
    let saved = 0;
    const ensure = createTokenRefresher({
      getSession: () => nearSession,
      saveSession: () => saved++,
      refreshToken: async () => {
        calls++;
        if (calls === 1) throw Object.assign(new Error("gagal"), { status });
        return freshToken;
      },
      now: () => NOW,
    });
    await ensure();
    assert.equal(calls, 1);
    assert.equal(saved, 0);
    await ensure();
    assert.equal(calls, 2);
    assert.equal(saved, 1);
  }
});

test("token demo, mock, kedaluwarsa, dan sesi kosong tidak di-refresh", async () => {
  const cases = [
    { session: { accessToken: "demo", user }, now: NOW },
    { session: { accessToken: "mock", user }, now: NOW },
    { session: { accessToken: jwt(1000, 2000), user }, now: (2000 + 1) * 1000 },
    { session: null, now: NOW },
  ];
  for (const c of cases) {
    let calls = 0;
    let saved = 0;
    const ensure = createTokenRefresher({
      getSession: () => c.session,
      saveSession: () => saved++,
      refreshToken: async () => {
        calls++;
        return freshToken;
      },
      now: () => c.now,
    });
    await ensure();
    assert.equal(calls, 0);
    assert.equal(saved, 0);
  }
});
