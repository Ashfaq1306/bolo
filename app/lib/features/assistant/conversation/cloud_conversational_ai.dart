import 'dart:async';

import 'package:cloud_functions/cloud_functions.dart';

import '../tools/tool_types.dart';
import 'conversation_context.dart';
import 'conversational_ai.dart';

/// The conversational AI through Bolo's own `assistantChat` Cloud Function
/// (functions/src/chat/). **Not deployed and not enabled**: it is only used
/// in a build with `--dart-define=BOLO_AI_BACKEND=true`, for an entitled
/// user (F4), behind [GuardedConversationalAi] (unlocked phone only). The
/// API key stays on the server; the app never talks to a model provider.
///
/// Sent: the user's sentence, the reply language and the recent turns
/// [ConversationContext.forAi] allows (no record answers, no private phone
/// data). Never records, contacts, memory or history.
class CloudConversationalAi implements ConversationalAi {
  CloudConversationalAi(this._functions);
  final FirebaseFunctions _functions;

  @override
  bool get available => true;

  @override
  Future<AiTurn> respond({required List<ConversationTurn> context, required String text, required String lang}) async {
    try {
      final callable = _functions.httpsCallable('assistantChat', options: HttpsCallableOptions(timeout: const Duration(seconds: 20)));
      final result = await callable.call<Map<String, dynamic>>(chatRequest(context: context, text: text, lang: lang));
      return aiTurnFromServer(Map<String, dynamic>.from(result.data), transcript: text);
    } on FirebaseFunctionsException catch (e) {
      throw AiException(aiFailureForCode(e.code));
    } on TimeoutException {
      throw const AiException(AiFailure.timeout);
    } on AiException {
      rethrow;
    } catch (_) {
      // Socket errors and the like: the phone is offline.
      throw const AiException(AiFailure.offline);
    }
  }
}

/// The request body (also checked by the server's Zod schema).
Map<String, Object> chatRequest({required List<ConversationTurn> context, required String text, required String lang}) => {
      'text': text,
      'lang': lang,
      'context': [
        for (final t in context.where((t) => !t.private).take(ConversationContext.maxTurns))
          {'role': t.role == TurnRole.user ? 'user' : 'assistant', 'text': t.text},
      ],
    };

/// The server's answer as an (untrusted) [AiTurn]; [checkAiTurn] validates
/// it on the phone before anything uses it. Malformed → a server failure.
AiTurn aiTurnFromServer(Map<String, dynamic> data, {required String transcript}) {
  final kind = AiTurnKind.values.where((k) => k.name == data['kind']).firstOrNull;
  if (kind == null) throw const AiException(AiFailure.server);
  final reply = data['reply'];
  final proposal = data['proposal'];
  ToolCall? call;
  if (proposal is Map) {
    final tool = proposal['tool'];
    final args = proposal['args'];
    if (tool is! String || args is! Map) throw const AiException(AiFailure.server);
    call = ToolCall(tool, Map<String, Object?>.from(args), transcript: transcript);
  }
  if (reply != null && reply is! String) throw const AiException(AiFailure.server);
  return AiTurn(kind: kind, reply: reply as String?, proposal: call);
}

/// Cloud Functions error codes → what Bolo tells the user.
AiFailure aiFailureForCode(String code) => switch (code) {
      'resource-exhausted' => AiFailure.quota,
      'unauthenticated' || 'permission-denied' => AiFailure.notEntitled,
      'deadline-exceeded' => AiFailure.timeout,
      'unavailable' => AiFailure.offline,
      _ => AiFailure.server,
    };
