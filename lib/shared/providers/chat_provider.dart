import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/services/api_client.dart';
import '../../core/services/token_storage_service.dart';
import '../../features/auth/presentation/providers/auth_providers.dart';
import '../models/chat_message.dart';

// Les fournisseurs de messagerie sont autoDispose : leurs données sont
// jetées dès que plus aucun écran ne les écoute. Sans cela, après une
// déconnexion puis une connexion avec un autre compte sur le même appareil,
// l'écran affichait encore les conversations et les partenaires du compte
// précédent — y compris l'utilisateur courant lui-même comme partenaire
// (blocage V2 n°3 : thread = soi-même, envoi rejeté en HTTP 400).
final chatMessagesProvider = FutureProvider.autoDispose
    .family<List<ChatMessage>, String>((ref, contactId) async {
  // Blocage 4 — cache de session : lié au compte connecté (voir
  // userNotificationsProvider). Sans cela, le thread affiché après un
  // changement de compte est celui de l'utilisateur précédent.
  final sessionUser = ref.watch(currentUserProvider);
  if (sessionUser == null && !TokenStorageService.isLoggedIn) return [];
  try {
    final response = await ApiClient().get('/api/messages/$contactId');
    if (response.data['success'] == true && response.data['data'] != null) {
      final list = response.data['data'] as List;
      return list
          .map((json) => ChatMessage.fromJson(json as Map<String, dynamic>))
          .toList();
    }
  } catch (_) {}
  return [];
});

final chatConversationsProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  // Blocage 4 — cache de session : le ZTT voyait les conversations
  // citoyen↔PME de la session précédente jusqu'au refresh manuel.
  final sessionUser = ref.watch(currentUserProvider);
  if (sessionUser == null && !TokenStorageService.isLoggedIn) return [];
  try {
    final response = await ApiClient().get('/api/messages/conversations');
    if (response.data['success'] == true && response.data['data'] != null) {
      return List<Map<String, dynamic>>.from(response.data['data']);
    }
  } catch (_) {}
  return [];
});

final availableContactsProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  // Blocage 4 — cache de session : lié au compte connecté.
  final sessionUser = ref.watch(currentUserProvider);
  if (sessionUser == null && !TokenStorageService.isLoggedIn) return [];
  try {
    final response = await ApiClient().get('/api/messages/contacts');
    if (response.data['success'] == true && response.data['data'] != null) {
      return List<Map<String, dynamic>>.from(response.data['data']);
    }
  } catch (_) {}
  return [];
});

class ChatActions {
  static Future<void> sendMessage({
    required WidgetRef ref,
    required String receiverId,
    required String content,
  }) async {
    final response = await ApiClient().post('/api/messages', data: {
      'receiverId': receiverId,
      'content': content,
    });
    if (response.data['success'] == true) {
      ref.invalidate(chatMessagesProvider(receiverId));
      ref.invalidate(chatConversationsProvider);
    } else {
      throw Exception(response.data['message'] ??
          'Erreur lors de l\'envoi du message');
    }
  }
}
