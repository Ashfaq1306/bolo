import { readFileSync } from "node:fs";
import { resolve } from "node:path";

import { initializeTestEnvironment, type RulesTestEnvironment } from "@firebase/rules-unit-testing";
import { doc, serverTimestamp, setDoc, Timestamp as ClientTimestamp } from "firebase/firestore";
import { initializeApp } from "firebase-admin/app";
import { getAuth } from "firebase-admin/auth";
import { getFirestore } from "firebase-admin/firestore";
import { afterAll, beforeAll, beforeEach, describe, expect, it } from "vitest";

import { dailyJob, deleteMyAccount, FRESH_MS, LATE_WRITES_MS, markId, requireEmulators, type Step } from "../src/delete_account.ts";

requireEmulators();
const project = process.env.GCLOUD_PROJECT!;
const app = initializeApp({ projectId: project });
const db = getFirestore(app);
const auth = getAuth(app);
const deps = { db, auth };
const HOUR = 3600_000;

const api = (path: string, body: object) =>
  fetch(`http://${process.env.FIREBASE_AUTH_EMULATOR_HOST}/identitytoolkit.googleapis.com/v1/${path}?key=fake`, {
    method: "POST",
    headers: { "content-type": "application/json" },
    body: JSON.stringify({ returnSecureToken: true, ...body }),
  }).then((r) => r.json() as Promise<{ idToken: string; localId: string }>);

const signUp = (name: string) => api("accounts:signUp", { email: `${name}@example.test`, password: "made-up-1" });
const signIn = (name: string) => api("accounts:signInWithPassword", { email: `${name}@example.test`, password: "made-up-1" });

/** Made-up records in every place Bolo uses, and one it doesn't know. */
async function fill(uid: string, each = 3) {
  const w = db.bulkWriter();
  void w.set(db.doc(`users/${uid}`), { locale: "bn" });
  for (const c of ["reminders", "tasks", "expenses", "ledger"]) {
    for (let i = 0; i < each; i++) void w.set(db.doc(`users/${uid}/${c}/r${i}`), { title: `made up ${i}` });
  }
  void w.set(db.doc(`users/${uid}/expenses/r0/later/x`), { a: 1 });
  void w.set(db.doc(`usage/${uid}`), { count: 2 });
  await w.close();
}
async function left(uid: string) {
  let n = (await db.doc(`usage/${uid}`).get()).exists ? 1 : 0;
  if ((await db.doc(`users/${uid}`).get()).exists) n++;
  for (const c of ["reminders", "tasks", "expenses", "ledger"]) n += (await db.collection(`users/${uid}/${c}`).get()).size;
  return n + (await db.collection(`users/${uid}/expenses/r0/later`).get()).size;
}
const FULL = 15; // 4 x 3 records, the profile, the quota, the nested one
const hasLogin = (uid: string) => auth.getUser(uid).then(() => true, () => false);
const mark = async (uid: string) => (await db.doc(`deletions/${markId(uid)}`).get()).data();

let rules: RulesTestEnvironment;
beforeAll(async () => {
  const [host, port] = process.env.FIRESTORE_EMULATOR_HOST!.split(":");
  rules = await initializeTestEnvironment({
    projectId: project,
    // Bolo's real rules, read only: nothing about them is changed.
    firestore: { host: host!, port: Number(port), rules: readFileSync(resolve(import.meta.dirname, "../../../firestore.rules"), "utf8") },
  });
});
afterAll(async () => rules.cleanup());
beforeEach(async () => {
  await rules.clearFirestore();
  await fetch(`http://${process.env.FIREBASE_AUTH_EMULATOR_HOST}/emulator/v1/projects/${project}/accounts`, { method: "DELETE" });
});

describe("deleting", () => {
  it("removes the records, quota and login, and nobody else's", async () => {
    const a = await signUp("alice");
    const b = await signUp("bob");
    await fill(a.localId);
    await fill(b.localId);
    await deleteMyAccount(deps, a.idToken);
    expect(await left(a.localId)).toBe(0);
    expect(await hasLogin(a.localId)).toBe(false);
    expect(await left(b.localId)).toBe(FULL);
    expect(await hasLogin(b.localId)).toBe(true);
  });

  it("copes with more records than one batch", async () => {
    const a = await signUp("alice");
    await fill(a.localId, 400);
    await deleteMyAccount(deps, a.idToken);
    expect(await left(a.localId)).toBe(0);
  });

  it("keeps a note without email or records, and in the end without the uid", async () => {
    const a = await signUp("alice");
    await fill(a.localId);
    await deleteMyAccount(deps, a.idToken);
    expect(Object.keys((await mark(a.localId))!).sort()).toEqual(["startedAt", "state", "sweepAt", "uid"]);
    await dailyJob({ ...deps, now: () => Date.now() + 2 * HOUR });
    const end = (await mark(a.localId))!;
    expect(end.state).toBe("done");
    expect(JSON.stringify(end)).not.toContain(a.localId);
  });

  it("two calls at once end the same way", async () => {
    const a = await signUp("alice");
    await fill(a.localId);
    await Promise.allSettled([deleteMyAccount(deps, a.idToken), deleteMyAccount(deps, a.idToken)]);
    await dailyJob({ ...deps, now: () => Date.now() + 2 * HOUR });
    expect(await left(a.localId)).toBe(0);
    expect(await hasLogin(a.localId)).toBe(false);
  });
});

describe("refusing changes nothing", () => {
  const refused = async (p: Promise<void>, code: string) => {
    await expect(p).rejects.toMatchObject({ code });
    expect((await db.collection("deletions").get()).size).toBe(0);
  };
  it("nobody signed in, or a made-up token", async () => {
    await refused(deleteMyAccount(deps, undefined), "unauthenticated");
    await refused(deleteMyAccount(deps, "not.a.token"), "unauthenticated");
  });
  it("an anonymous guest", async () => {
    const g = await api("accounts:signUp", {});
    await fill(g.localId);
    await refused(deleteMyAccount(deps, g.idToken), "anonymous");
    expect(await left(g.localId)).toBe(FULL);
  });
  it("a sign-in from longer ago; signing in again helps", async () => {
    const a = await signUp("alice");
    await fill(a.localId);
    await refused(deleteMyAccount({ ...deps, now: () => Date.now() + FRESH_MS + 60_000 }, a.idToken), "sign-in-again");
    expect(await left(a.localId)).toBe(FULL);
    await deleteMyAccount(deps, (await signIn("alice")).idToken);
    expect(await left(a.localId)).toBe(0);
  });
  it("a token whose login is already gone", async () => {
    const a = await signUp("alice");
    await auth.deleteUser(a.localId);
    await refused(deleteMyAccount(deps, a.idToken), "unauthenticated");
  });
  it("anything but the emulators", () => {
    expect(() => requireEmulators({})).toThrow();
    expect(() => requireEmulators({ FIRESTORE_EMULATOR_HOST: "x", FIREBASE_AUTH_EMULATOR_HOST: "x", GCLOUD_PROJECT: "bolo-bd" })).toThrow();
  });
});

describe("stopping halfway", () => {
  const stopAt = (at: Step) => (s: Step) => {
    if (s === at) throw new Error("power cut");
  };
  const steps: Step[] = ["marked", "records", "usage", "login", "closed"];

  it.each(steps)("after '%s': the daily job finishes it", async (at) => {
    const a = await signUp("alice");
    await fill(a.localId);
    await expect(deleteMyAccount({ ...deps, onStep: stopAt(at) }, a.idToken)).rejects.toThrow("power cut");
    await dailyJob({ ...deps, now: () => Date.now() + HOUR });
    await dailyJob({ ...deps, now: () => Date.now() + 3 * HOUR });
    expect(await left(a.localId)).toBe(0);
    expect(await hasLogin(a.localId)).toBe(false);
    expect((await mark(a.localId))!.state).toBe("done");
  });

  it.each(["marked", "records", "usage"] as Step[])("after '%s': the user can still sign in and try again", async (at) => {
    const a = await signUp("alice");
    await fill(a.localId);
    await expect(deleteMyAccount({ ...deps, onStep: stopAt(at) }, a.idToken)).rejects.toThrow();
    await deleteMyAccount(deps, (await signIn("alice")).idToken);
    expect(await left(a.localId)).toBe(0);
    expect(await hasLogin(a.localId)).toBe(false);
  });

  it("the job leaves one alone that has only just begun", async () => {
    const a = await signUp("alice");
    await fill(a.localId);
    await expect(deleteMyAccount({ ...deps, onStep: stopAt("marked") }, a.idToken)).rejects.toThrow();
    expect(await dailyJob(deps)).toEqual({ finished: 0, swept: 0, failed: 0 });
    expect(await left(a.localId)).toBe(FULL);
  });
});

describe("another phone", () => {
  const lateWrite = (uid: string) =>
    setDoc(doc(rules.authenticatedContext(uid).firestore(), `users/${uid}/expenses/late`), {
      amountPoisha: 100, currency: "BDT", category: "food", note: "", spentAt: ClientTimestamp.now(),
      source: "manual", schemaVersion: 1, createdAt: serverTimestamp(), updatedAt: serverTimestamp(),
    });

  it("can still write after the deletion (Bolo's rules allow it); the job removes that", async () => {
    const a = await signUp("alice");
    await fill(a.localId);
    await deleteMyAccount(deps, a.idToken);
    await lateWrite(a.localId); // the token is valid for up to an hour
    expect(await left(a.localId)).toBe(1);
    expect((await dailyJob(deps)).swept).toBe(0); // too early: more may come
    expect((await dailyJob({ ...deps, now: () => Date.now() + LATE_WRITES_MS + 1000 })).swept).toBe(1);
    expect(await left(a.localId)).toBe(0);
  });

  it("a new account with the same email is someone else: the job doesn't touch it", async () => {
    const old = await signUp("alice");
    await deleteMyAccount(deps, old.idToken);
    const fresh = await signUp("alice");
    await fill(fresh.localId);
    expect(fresh.localId).not.toBe(old.localId);
    await dailyJob({ ...deps, now: () => Date.now() + 2 * HOUR });
    expect(await left(fresh.localId)).toBe(FULL);
    expect(await hasLogin(fresh.localId)).toBe(true);
  });
});
