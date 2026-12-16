import Anthropic from "@anthropic-ai/sdk";
import { betaZodOutputFormat } from "@anthropic-ai/sdk/helpers/beta/zod";

import { buildChatMessages, CHAT_SYSTEM_PROMPT } from "./prompt";
import { ChatTurnSchema, type ChatRequest, type ChatTurn } from "./schema";

/**
 * The model for conversation. A placeholder until the provider evaluation
 * (docs/20 § 20.8) picks one with measured Bangla quality and cost; change
 * it here only.
 */
export const CHAT_MODEL = "claude-opus-5-5";

export interface ChatModelResult {
  output: ChatTurn | null;
  stopReason: string | null;
  refused: boolean;
  inputTokens: number;
  outputTokens: number;
  cacheReadTokens: number;
}

export async function callChatModel(client: Anthropic, req: ChatRequest): Promise<ChatModelResult> {
  const response = await client.beta.messages.parse({
    model: CHAT_MODEL,
    max_tokens: 4096,
    // A safety decline is re-run on Anthropic's recommended fallback model.
    betas: ["server-side-fallback-2026-07-01"],
    fallbacks: "default",
    // Conversation, not hard reasoning: low effort keeps replies quick and cheap.
    output_config: { effort: "low", format: betaZodOutputFormat(ChatTurnSchema) },
    system: CHAT_SYSTEM_PROMPT,
    cache_control: { type: "ephemeral" },
    messages: buildChatMessages(req),
  });
  const refused = response.stop_reason === "refusal";
  const usable = response.stop_reason === "end_turn" && response.parsed_output != null;
  return {
    output: usable ? response.parsed_output : null,
    stopReason: response.stop_reason ?? null,
    refused,
    inputTokens: response.usage.input_tokens,
    outputTokens: response.usage.output_tokens,
    cacheReadTokens: response.usage.cache_read_input_tokens ?? 0,
  };
}
