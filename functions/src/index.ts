import { createHash } from "node:crypto";

import Anthropic from "@anthropic-ai/sdk";
import { initializeApp } from "firebase-admin/app";
import { getFirestore } from "firebase-admin/firestore";
import { setGlobalOptions } from "firebase-functions";
import { HttpsError, onCall } from "firebase-functions/https";
import * as logger from "firebase-functions/logger";
import { defineSecret } from "firebase-functions/params";

import { callChatModel, CHAT_MODEL } from "./chat/ai";
import { mockChat } from "./chat/mock";
import { ChatRequestSchema } from "./chat/schema";
import { emptyChat, sanitizeChat } from "./chat/validate";
import { callModel, MODEL } from "./parse/ai";
import { buildCalendar } from "./parse/calendar";
import { mockParse } from "./parse/mock";
import { MAX_TEXT_CHARS, ParseRequestSchema } from "./parse/schema";
import { sanitize, unknownResponse } from "./parse/validate";
import { consumeQuota } from "./quota";

initializeApp();

// Mumbai: closest region to Dhaka, same as Firestore. maxInstances caps cost.
setGlobalOptions({ region: "asia-south1", maxInstances: 10 });

/** Stored in Google Secret Manager: `firebase functions:secrets:set ANTHROPIC_API_KEY`. */
const anthropicKey = defineSecret("ANTHROPIC_API_KEY");

/**
 * Set to true before public launch, once App Check (Play Integrity) is set up
 * in the app (docs/06). Then requests from modified apps/scripts are rejected.
 */
const ENFORCE_APP_CHECK = false;

const hashUid = (uid: string) => createHash("sha256").update(uid).digest("hex").slice(0, 12);

/**
 * parseCommand: text → proposed structured command.
 * It ONLY proposes. It never writes user records; the app saves after the
 * user confirms (docs/04 ADR-4).
 */
export const parseCommand = onCall(
  {
    secrets: [anthropicKey],
    enforceAppCheck: ENFORCE_APP_CHECK,
    memory: "256MiB",
    timeoutSeconds: 20,
  },
  async (request) => {
    const uid = request.auth?.uid;
    if (!uid) throw new HttpsError("unauthenticated", "Sign in first.");

    const parsed = ParseRequestSchema.safeParse(request.data);
    if (!parsed.success) throw new HttpsError("invalid-argument", "Bad request.");
    const text = parsed.data.text.trim().replace(/\s+/g, " ");
    if (text.length === 0 || text.length > MAX_TEXT_CHARS) {
      throw new HttpsError("invalid-argument", `Text must be 1-${MAX_TEXT_CHARS} characters.`);
    }

    const now = new Date();
    const db = getFirestore();
    if (!(await consumeQuota(db, uid, now))) {
      throw new HttpsError("resource-exhausted", "Daily voice-command limit reached.");
    }

    const cal = buildCalendar(now);
    const started = Date.now();

    // Free local testing without an API key (emulator only).
    if (process.env.MOCK_AI === "true" && process.env.FUNCTIONS_EMULATOR === "true") {
      return sanitize(mockParse(text, cal), now);
    }

    try {
      const client = new Anthropic({ apiKey: anthropicKey.value(), maxRetries: 1, timeout: 15_000 });
      const result = await callModel(client, text, cal, parsed.data.locale);
      const response = result.output ? sanitize(result.output, now, text) : unknownResponse();

      // Log usage for cost tracking. NEVER log the user's text (docs/06).
      logger.info("parseCommand", {
        user: hashUid(uid),
        model: MODEL,
        intent: response.intent,
        stopReason: result.stopReason,
        inputTokens: result.inputTokens,
        outputTokens: result.outputTokens,
        cacheReadTokens: result.cacheReadTokens,
        latencyMs: Date.now() - started,
      });
      return response;
    } catch (err) {
      if (err instanceof Anthropic.RateLimitError) {
        logger.warn("AI rate limited", { user: hashUid(uid) });
        throw new HttpsError("unavailable", "Busy, please retry.");
      }
      if (err instanceof Anthropic.AuthenticationError) {
        logger.error("AI authentication failed: check ANTHROPIC_API_KEY secret");
        throw new HttpsError("internal", "Server configuration error.");
      }
      if (err instanceof Anthropic.APIConnectionError) {
        logger.warn("AI connection error", { user: hashUid(uid) });
        throw new HttpsError("unavailable", "AI service unreachable.");
      }
      if (err instanceof Anthropic.APIError) {
        logger.error("AI API error", { status: err.status, user: hashUid(uid) });
        throw new HttpsError("internal", "AI service error.");
      }
      logger.error("parseCommand failed", { user: hashUid(uid), error: String(err) });
      throw new HttpsError("internal", "Unexpected error.");
    }
  },
);

/**
 * assistantChat: one conversational turn (docs/20 § 20.6). NOT DEPLOYED.
 *
 * It only answers or proposes. It never writes records and never runs a
 * tool: the app validates any proposal again (checkAiTurn), asks the user,
 * and runs it itself. The app calls it only in a build with
 * BOLO_AI_BACKEND=true, for an entitled user, with the phone unlocked.
 * Records are never sent here (the app strips record answers from context).
 */
export const assistantChat = onCall(
  {
    secrets: [anthropicKey],
    enforceAppCheck: ENFORCE_APP_CHECK,
    memory: "256MiB",
    timeoutSeconds: 30,
  },
  async (request) => {
    const uid = request.auth?.uid;
    if (!uid) throw new HttpsError("unauthenticated", "Sign in first.");
    const parsed = ChatRequestSchema.safeParse(request.data);
    if (!parsed.success) throw new HttpsError("invalid-argument", "Bad request.");
    const req = { ...parsed.data, text: parsed.data.text.trim() };
    if (req.text.length === 0) throw new HttpsError("invalid-argument", "Empty text.");

    // Shares the per-user daily and monthly AI limit with parseCommand.
    if (!(await consumeQuota(getFirestore(), uid, new Date()))) {
      throw new HttpsError("resource-exhausted", "Daily AI limit reached.");
    }
    if (process.env.MOCK_AI === "true" && process.env.FUNCTIONS_EMULATOR === "true") {
      return sanitizeChat(mockChat(req));
    }
    const started = Date.now();
    try {
      const client = new Anthropic({ apiKey: anthropicKey.value(), maxRetries: 1, timeout: 25_000 });
      const result = await callChatModel(client, req);
      const response = result.output ? sanitizeChat(result.output) : emptyChat();
      // Usage only. NEVER the user's text or the reply.
      logger.info("assistantChat", {
        user: hashUid(uid),
        model: CHAT_MODEL,
        kind: response.kind,
        proposal: response.proposal?.tool ?? null,
        stopReason: result.stopReason,
        refused: result.refused,
        inputTokens: result.inputTokens,
        outputTokens: result.outputTokens,
        cacheReadTokens: result.cacheReadTokens,
        latencyMs: Date.now() - started,
      });
      return response;
    } catch (err) {
      if (err instanceof Anthropic.RateLimitError) throw new HttpsError("unavailable", "Busy, please retry.");
      if (err instanceof Anthropic.AuthenticationError) {
        logger.error("AI authentication failed: check ANTHROPIC_API_KEY secret");
        throw new HttpsError("internal", "Server configuration error.");
      }
      if (err instanceof Anthropic.APIConnectionTimeoutError) throw new HttpsError("deadline-exceeded", "AI took too long.");
      if (err instanceof Anthropic.APIConnectionError) throw new HttpsError("unavailable", "AI service unreachable.");
      if (err instanceof Anthropic.APIError) {
        logger.error("AI API error", { status: err.status, user: hashUid(uid) });
        throw new HttpsError("internal", "AI service error.");
      }
      logger.error("assistantChat failed", { user: hashUid(uid), error: err instanceof Error ? err.name : "unknown" });
      throw new HttpsError("internal", "Unexpected error.");
    }
  },
);
