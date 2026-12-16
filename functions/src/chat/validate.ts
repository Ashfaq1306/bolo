import { MAX_REPLY_CHARS, type ChatResponse, type ChatTurn } from "./schema";
import { TOOL_CONTRACT } from "./tool_contract";

/**
 * A reply that says an action was done. The app has the same check
 * (`claimsCompletedAction`); only the phone reports results.
 */
export function claimsCompletedAction(reply: string): boolean {
  const t = reply.toLowerCase();
  return /(^|[^a-z])(i.?ve (saved|sent|set|added|created|recorded|called|deleted|paid|transferred|booked|scheduled|updated|noted)|(has|have) been (saved|sent|set|added|created|recorded|deleted|paid|scheduled|updated|transferred))([^a-z]|$)|করে দিয়েছি|সেভ করেছি|পাঠিয়ে দিয়েছি|সেট করেছি|যোগ করেছি|লিখে রেখেছি/.test(
    t,
  );
}

/** Keeps a proposal only if its tool and argument names are in the contract. */
export function checkProposal(p: ChatTurn["proposal"]): ChatResponse["proposal"] {
  if (!p) return null;
  const spec = TOOL_CONTRACT.find((t) => t.id === p.tool);
  if (!spec) return null;
  let args: unknown;
  try {
    args = JSON.parse(p.args_json);
  } catch {
    return null;
  }
  if (typeof args !== "object" || args === null || Array.isArray(args)) return null;
  const known = new Set(Object.keys(spec.args));
  for (const key of Object.keys(args)) if (!known.has(key)) return null;
  for (const [name, a] of Object.entries(spec.args)) {
    if ((a as { required: boolean }).required && !(name in args)) return null;
  }
  return { tool: p.tool, args: args as Record<string, unknown> };
}

/**
 * The model's turn made safe to return: bad replies are dropped (never
 * shortened), a valid proposal wins over text, and nothing claims an action.
 */
export function sanitizeChat(turn: ChatTurn): ChatResponse {
  const proposal = checkProposal(turn.proposal);
  let reply = turn.reply?.trim() || null;
  // eslint-disable-next-line no-control-regex
  if (reply && (reply.length > MAX_REPLY_CHARS || /[\u0000-\u0008\u000B\u000C\u000E-\u001F\u007F]/.test(reply) || claimsCompletedAction(reply))) reply = null;
  if (proposal) return { kind: turn.kind, reply: null, proposal };
  return { kind: turn.kind, reply, proposal: null };
}

/** Nothing usable: the app then falls back on its own answers. */
export const emptyChat = (): ChatResponse => ({ kind: "answer", reply: null, proposal: null });
