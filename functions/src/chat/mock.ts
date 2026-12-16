import type { ChatRequest, ChatTurn } from "./schema";

/** Emulator-only stand-in (MOCK_AI=true): no API key, no cost. */
export function mockChat(req: ChatRequest): ChatTurn {
  if (/torch|flashlight|টর্চ/i.test(req.text)) return { kind: "suggestion", reply: null, proposal: { tool: "flashlight", args_json: '{"on": true}' } };
  return {
    kind: "answer",
    reply: req.lang === "bn" ? "এটা পরীক্ষার উত্তর (মক)।" : "This is a test answer (mock).",
    proposal: null,
  };
}
