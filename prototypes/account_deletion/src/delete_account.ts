/**
 * PROTOTYPE (docs/47): deleting a registered Bolo account. Emulators only.
 *
 * Order: note it, records, quota, login last. Every step can run again, so a
 * stop anywhere leaves something that the user (who can still sign in) or the
 * daily job can finish.
 */
import { createHash } from "node:crypto";

import type { Auth } from "firebase-admin/auth";
import { FieldValue, Timestamp, type Firestore } from "firebase-admin/firestore";

export type Refusal = "unauthenticated" | "anonymous" | "sign-in-again";

export class DeletionRefused extends Error {
  constructor(readonly code: Refusal) {
    super(code);
  }
}

export type Step = "marked" | "records" | "usage" | "login" | "closed";

export interface Deps {
  db: Firestore;
  auth: Auth;
  now?: () => number;
  /** Called after each step; tests throw here to stop halfway. */
  onStep?: (step: Step) => void;
}

/** How fresh the sign-in must be. */
export const FRESH_MS = 5 * 60_000;

/**
 * An ID token keeps working for up to an hour after its login is gone, so
 * another phone can still write. What it wrote is removed after this long.
 */
export const LATE_WRITES_MS = 65 * 60_000;

/** The note's name: says nothing about who it was. */
export const markId = (uid: string) => createHash("sha256").update(uid).digest("hex");

/** This code must never reach a real project, whatever the caller passes. */
export function requireEmulators(env: NodeJS.ProcessEnv = process.env) {
  const project = env.GCLOUD_PROJECT ?? "";
  if (!env.FIRESTORE_EMULATOR_HOST || !env.FIREBASE_AUTH_EMULATOR_HOST || !project.startsWith("demo-")) {
    throw new Error("prototype: emulators with a demo- project only");
  }
}

/**
 * What the app would call. The account is the one in the verified token;
 * anything else the caller sends is not even looked at.
 */
export async function deleteMyAccount(deps: Deps, idToken: string | undefined): Promise<void> {
  requireEmulators();
  const now = (deps.now ?? Date.now)();
  let token;
  try {
    // true: a revoked or deleted login is refused although its token is valid.
    token = await deps.auth.verifyIdToken(idToken ?? "", true);
  } catch {
    throw new DeletionRefused("unauthenticated");
  }
  if (token.firebase.sign_in_provider === "anonymous") throw new DeletionRefused("anonymous");
  if (now - token.auth_time * 1000 > FRESH_MS) throw new DeletionRefused("sign-in-again");

  const mark = deps.db.doc(`deletions/${markId(token.uid)}`);
  // The uid stays only until the deletion is finished: without it the daily
  // job could not know whose records to remove (a hash can't be turned back).
  await mark.set({ state: "started", uid: token.uid, startedAt: Timestamp.fromMillis(now) });
  deps.onStep?.("marked");
  await finish(deps, token.uid, now);
}

async function finish(deps: Deps, uid: string, now: number) {
  const { db, auth, onStep } = deps;
  await db.recursiveDelete(db.doc(`users/${uid}`));
  onStep?.("records");
  await db.doc(`usage/${uid}`).delete();
  onStep?.("usage");
  try {
    await auth.deleteUser(uid);
  } catch (e) {
    if ((e as { code?: string }).code !== "auth/user-not-found") throw e;
  }
  onStep?.("login");
  await db.doc(`deletions/${markId(uid)}`).update({ state: "login-deleted", sweepAt: Timestamp.fromMillis(now + LATE_WRITES_MS) });
  onStep?.("closed");
}

/**
 * The daily job: finishes what stopped halfway, and removes what other phones
 * wrote with a token that was still valid. Counts only, so safe to log.
 */
export async function dailyJob(deps: Deps): Promise<{ finished: number; swept: number; failed: number }> {
  requireEmulators();
  const now = (deps.now ?? Date.now)();
  const out = { finished: 0, swept: 0, failed: 0 };
  for (const d of (await deps.db.collection("deletions").where("state", "in", ["started", "login-deleted"]).get()).docs) {
    const uid = d.get("uid") as string;
    try {
      if (d.get("state") === "started") {
        // Younger ones may still be running.
        if (now - (d.get("startedAt") as Timestamp).toMillis() < FRESH_MS) continue;
        await finish(deps, uid, now);
        out.finished++;
      } else if ((d.get("sweepAt") as Timestamp).toMillis() <= now) {
        await deps.db.recursiveDelete(deps.db.doc(`users/${uid}`));
        await deps.db.doc(`usage/${uid}`).delete();
        await d.ref.update({ state: "done", uid: FieldValue.delete(), doneAt: Timestamp.fromMillis(now) });
        out.swept++;
      }
    } catch {
      out.failed++; // one account's trouble doesn't stop the others
    }
  }
  return out;
}
