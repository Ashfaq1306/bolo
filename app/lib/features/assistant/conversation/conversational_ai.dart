import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../tools/tool_catalog.dart';
import '../tools/tool_types.dart';
import 'conversation_context.dart';

/// The seam for **general conversation** with a cloud model (docs/14 § AI).
///
/// Status: interface only. No provider is connected, because a real model
/// needs the backend (Blaze plan, API key in Secret Manager, a deployed
/// function), which needs the founders' approval (CLAUDE.md, ADR-12). Until
/// then [NoConversationalAi] is used and Bolo says honestly what it can't
/// do. There are no canned "AI" answers.
///
/// Contract for any future implementation (Claude via a Cloud Function,
/// or another provider behind the same function):
/// - The app sends only the current conversation's recent turns
///   ([ConversationContext.recent]) and the user's text, never records,
///   contacts or memory unless a tool result is explicitly passed back.
/// - The model may answer with text and/or **propose** one tool call from
///   [toolRegistry]. [checkAiTurn] validates the proposal on the phone;
///   execution, confirmation and saving stay with the app.
/// - API keys live on the server only.
abstract class ConversationalAi {
  /// False when no backend is configured (the default).
  bool get available;

  Future<AiTurn> respond({required List<ConversationTurn> context, required String text, required String lang});
}

/// What the model returned. Untrusted until [checkAiTurn].
class AiTurn {
  const AiTurn({this.reply, this.proposal});

  /// What Bolo says. Must not claim that an action happened: only the
  /// app reports results, after running a tool.
  final String? reply;
  final ToolCall? proposal;
}

class AiUnavailable implements Exception {
  const AiUnavailable();
}

class NoConversationalAi implements ConversationalAi {
  const NoConversationalAi();
  @override
  bool get available => false;
  @override
  Future<AiTurn> respond({required List<ConversationTurn> context, required String text, required String lang}) => Future.error(const AiUnavailable());
}

final conversationalAiProvider = Provider<ConversationalAi>((ref) => const NoConversationalAi());

/// Why a model's turn was rejected (for tests and logs; never shown).
enum AiRejection { empty, tooLong, malformed, claimsAction, toolNotAllowed, toolInvalid }

/// Longest reply Bolo will show or speak.
const maxAiReplyChars = 1000;

/// A reply that says an action **was** done ("Done, I've saved it",
/// "পাঠিয়ে দিয়েছি", "save kore disi"). Only the app reports results, after
/// running a tool, so such text from a model is never shown (F11).
bool claimsCompletedAction(String reply) {
  final t = reply.toLowerCase();
  return RegExp(
    r"(^|[^a-z])(done|completed|successfully|i.?ve (saved|sent|set|added|created|recorded|called|deleted|paid|transferred|booked|scheduled|turned|opened|reminded|updated|noted)"
    // "I set a reminder" is a claim; "Shall I set a reminder?" is a suggestion.
    r"|(?<!(shall|should|can|could|may|might|will|would|to|let me|want me to) )i (have )?(saved|sent|set|added|created|recorded|called|deleted|paid|transferred|booked|scheduled|turned|updated|noted) (it|that|the|your|a|an|you)"
    r"|(has|have) been (saved|sent|set|added|created|recorded|deleted|paid|scheduled|updated|transferred))([^a-z]|$)"
    r'|(kore|kora) (disi|diyechi|diyeci|dilam|hoyeche|hoise)|save (korsi|korechi|kore disi)|pathiye (disi|diyechi|dilam)|hoye ?(geche|gese)'
    r'|করে দিয়েছি|করে দিলাম|সেভ করেছি|সেভ করে দিয়েছি|পাঠিয়েছি|পাঠিয়ে দিয়েছি|পাঠিয়ে দিলাম|সেট করেছি|যোগ করেছি|লিখে রেখেছি|হয়ে গেছে|সম্পন্ন|ডিলিট করেছি|মুছে দিয়েছি',
  ).hasMatch(t);
}

/// Checks a model's turn before anything uses it (F11, F12):
/// - a reply must be non-empty, at most [maxAiReplyChars], plain text (no
///   control characters), and must not claim that an action happened;
///   otherwise the reply is dropped (never shortened or rewritten);
/// - a proposed tool must be on [aiProposableTools], exist, and pass the
///   registry's schema (name, argument types, enums, ranges, lengths) and
///   risk check; the confirmation/unlock rules come from the registry, never
///   from the model;
/// - when both are present only the proposal is kept: a reply can't
///   announce a result before the tool has run.
/// Returns null when nothing usable is left; [onReject] reports why.
AiTurn? checkAiTurn(AiTurn turn, {required String lang, void Function(AiRejection)? onReject}) {
  String? reply = turn.reply?.trim();
  if (reply != null) {
    AiRejection? why;
    if (reply.isEmpty) {
      why = AiRejection.empty;
    } else if (reply.length > maxAiReplyChars) {
      why = AiRejection.tooLong;
    } else if (RegExp(r'[\u0000-\u0008\u000B\u000C\u000E-\u001F\u007F]').hasMatch(reply)) {
      why = AiRejection.malformed;
    } else if (claimsCompletedAction(reply)) {
      why = AiRejection.claimsAction;
    }
    if (why != null) {
      onReject?.call(why);
      reply = null;
    }
  }
  ToolCall? proposal;
  final p = turn.proposal;
  if (p != null) {
    if (!aiProposableTools.contains(p.id)) {
      onReject?.call(AiRejection.toolNotAllowed);
    } else {
      try {
        proposal = toolRegistry.validate(ToolCall(p.id, p.args, lang: lang, transcript: p.transcript));
      } on ToolValidationError {
        onReject?.call(AiRejection.toolInvalid);
      }
    }
  }
  if (proposal != null) return AiTurn(proposal: proposal);
  if (reply == null) return null;
  return AiTurn(reply: reply);
}

/// Whether this build may use the cloud AI for this user (F4).
///
/// Two independent conditions: the backend is switched on for the build
/// (`--dart-define=BOLO_AI_BACKEND=true`, only after an approved deploy)
/// **and** the user is entitled. A registered account is entitled; a guest
/// only if guest cloud AI was explicitly approved, which is a reviewed code
/// change ([guestCloudAiApproved]), never a build flag.
bool cloudAiEligible({required bool backendEnabled, required String? registeredUid, bool guestApproved = guestCloudAiApproved}) {
  if (!backendEnabled) return false;
  if (registeredUid != null && registeredUid.isNotEmpty) return true;
  return guestApproved;
}

/// Guest cloud AI needs a founder decision (docs/11 § 11.5 #3). Keep false.
const guestCloudAiApproved = false;
