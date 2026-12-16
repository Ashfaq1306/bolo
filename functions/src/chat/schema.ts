import { z } from "zod";

import { TOOL_CONTRACT } from "./tool_contract";

/** Limits match the app (conversation_context.dart, conversational_ai.dart). */
export const MAX_CHAT_TEXT = 500;
export const MAX_TURN_TEXT = 500;
export const MAX_TURNS = 12;
export const MAX_REPLY_CHARS = 4000;

export const PROPOSABLE_TOOLS = TOOL_CONTRACT.map((t) => t.id) as unknown as [string, ...string[]];

/** What the app sends (cloud_conversational_ai.dart `chatRequest`). */
export const ChatRequestSchema = z.object({
  text: z.string().min(1).max(MAX_CHAT_TEXT),
  lang: z.enum(["bn", "en"]),
  context: z
    .array(z.object({ role: z.enum(["user", "assistant"]), text: z.string().min(1).max(MAX_TURN_TEXT) }))
    .max(MAX_TURNS)
    .default([]),
});
export type ChatRequest = z.infer<typeof ChatRequestSchema>;

/**
 * What the model must return (a structured-output format). `args_json` is a
 * JSON object as a string, because tool arguments differ per tool; it is
 * parsed and checked against the contract afterwards (validate.ts), and the
 * phone validates it again with the full registry.
 */
export const ChatTurnSchema = z.object({
  kind: z.enum(["answer", "suggestion", "clarify"]).describe("answer: a reply to a question; suggestion: an offer of something Bolo could do; clarify: a question back"),
  reply: z.string().nullable().describe("What Bolo says, in the user's language. Null only when proposing a tool."),
  proposal: z
    .object({
      tool: z.enum(PROPOSABLE_TOOLS),
      args_json: z.string().describe("The tool's arguments as a JSON object, e.g. {\"on\": true}"),
    })
    .nullable()
    .describe("At most one tool for the phone to propose to the user. Null for a plain reply."),
});
export type ChatTurn = z.infer<typeof ChatTurnSchema>;

/** What the function returns to the app (cloud_conversational_ai.dart `aiTurnFromServer`). */
export interface ChatResponse {
  kind: ChatTurn["kind"];
  reply: string | null;
  proposal: { tool: string; args: Record<string, unknown> } | null;
}
