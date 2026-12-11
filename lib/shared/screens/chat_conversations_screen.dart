import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/services/token_storage_service.dart';
import '../../core/theme/app_colors.dart';
import '../providers/chat_provider.dart';

class ChatConversationsScreen extends ConsumerStatefulWidget {
  const ChatConversationsScreen({super.key});

  @override
  ConsumerState<ChatConversationsScreen> createState() =>
      _ChatConversationsScreenState();
}

class _ChatConversationsScreenState
    extends ConsumerState<ChatConversationsScreen> {
  String? _currentUserId;

  @override
  void initState() {
    super.initState();
    _loadCurrentUserId();
    // Recharger à chaque ouverture : les fournisseurs sont conservés entre
    // les sessions, donc sans ce rechargement l'écran affichait encore les
    // conversations et partenaires du compte précédent — y compris
    // l'utilisateur courant lui-même comme partenaire (blocage V2 n°3).
    // NB : ref.invalidate() ne peut pas être appelé dans initState() — il
    // dépend du ProviderScope hérité, encore en cours d'initialisation
    // (écran rouge sinon) — on diffère donc après la première frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.invalidate(chatConversationsProvider);
      ref.invalidate(availableContactsProvider);
    });
  }

  Future<void> _loadCurrentUserId() async {
    final userData = await TokenStorageService.getUserData();
    if (mounted && userData != null) {
      setState(() {
        _currentUserId =
            (userData['_id'] ?? userData['id'] ?? '').toString();
      });
    }
  }

  /// L'utilisateur courant ne peut pas être son propre partenaire : toute
  /// entrée le désignant (donnée périmée d'une session précédente) est
  /// écartée pour éviter d'ouvrir un thread « soi-même ».
  bool _isSelf(Map<String, dynamic> entry) {
    if (_currentUserId == null || _currentUserId!.isEmpty) return false;
    final contact = entry['contact'] as Map<String, dynamic>?;
    final id = ((contact?['_id'] ?? contact?['id']) ?? entry['_id'] ?? entry['id'] ?? '')
        .toString();
    return id.isNotEmpty && id == _currentUserId;
  }

  void _openChat(String id, String name, String role) {
    if (id.isEmpty) return;
    if (_currentUserId != null &&
        _currentUserId!.isNotEmpty &&
        id == _currentUserId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Impossible d\'ouvrir une conversation avec vous-même. Choisissez un partenaire.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    context.push(
        '/chat?contactId=$id&contactName=${Uri.encodeComponent(name)}&contactRole=${Uri.encodeComponent(role)}');
  }

  @override
  Widget build(BuildContext context) {
    final conversationsAsync = ref.watch(chatConversationsProvider);
    final contactsAsync = ref.watch(availableContactsProvider);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Messagerie & Échanges',
            style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              ref.invalidate(chatConversationsProvider);
              ref.invalidate(availableContactsProvider);
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(chatConversationsProvider);
          ref.invalidate(availableContactsProvider);
        },
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 12),
          children: [
            // Section Partenaires disponibles
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Row(
                children: [
                  const Icon(Icons.handshake_outlined,
                      size: 18, color: AppColors.primary),
                  const SizedBox(width: 8),
                  const Text(
                    'Partenaires disponibles',
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary),
                  ),
                ],
              ),
            ),
            SizedBox(
              height: 104,
              child: contactsAsync.when(
                data: (contacts) {
                  final visible =
                      contacts.where((c) => !_isSelf(c)).toList();
                  if (visible.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 20),
                      child: Center(
                        child: Text(
                          'Aucun partenaire enregistré pour l\'instant',
                          style: TextStyle(
                              color: AppColors.textHint, fontSize: 13),
                        ),
                      ),
                    );
                  }
                  return ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    itemCount: visible.length,
                    itemBuilder: (context, index) {
                      final c = visible[index];
                      final name = (c['name'] ?? 'Partenaire').toString();
                      final id = (c['_id'] ?? c['id'] ?? '').toString();
                      final role = (c['role'] ?? '').toString();

                      return InkWell(
                        onTap: () => _openChat(id, name, role),
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          width: 82,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 4, vertical: 8),
                          child: Column(
                            children: [
                              CircleAvatar(
                                radius: 24,
                                backgroundColor: AppColors.primary
                                    .withValues(alpha: 0.15),
                                child: Text(
                                  name.isNotEmpty
                                      ? name[0].toUpperCase()
                                      : 'P',
                                  style: const TextStyle(
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.bold),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w500),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
                loading: () => const Center(
                    child:
                        CircularProgressIndicator(color: AppColors.primary)),
                error: (_, __) => const SizedBox(),
              ),
            ),
            const Divider(height: 24),

            // Section Conversations
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Text(
                'Discussions récentes',
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary),
              ),
            ),
            conversationsAsync.when(
              data: (conversations) {
                final visible = conversations
                    .where((conv) => !_isSelf(conv))
                    .toList();
                if (visible.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.all(32.0),
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.forum_outlined,
                              size: 48, color: Colors.grey.shade400),
                          const SizedBox(height: 12),
                          const Text(
                            'Aucune discussion active',
                            style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 15,
                                fontWeight: FontWeight.w500),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Sélectionnez un partenaire ci-dessus pour entamer un échange direct.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                color: AppColors.textHint, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: visible.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final conv = visible[index];
                    final contact =
                        conv['contact'] as Map<String, dynamic>? ?? {};
                    final lastMsg =
                        conv['lastMessage'] as Map<String, dynamic>? ?? {};
                    final unreadCount =
                        (conv['unreadCount'] as num?)?.toInt() ?? 0;
                    final contactName =
                        (contact['name'] ?? 'Partenaire').toString();
                    final contactId =
                        (contact['_id'] ?? contact['id'] ?? '').toString();
                    final role = (contact['role'] ?? '').toString();

                    DateTime? date;
                    if (lastMsg['createdAt'] != null) {
                      date = DateTime.tryParse(lastMsg['createdAt'].toString());
                    }

                    return ListTile(
                      onTap: () => _openChat(contactId, contactName, role),
                      leading: CircleAvatar(
                        backgroundColor:
                            AppColors.primary.withValues(alpha: 0.15),
                        child: Text(
                          contactName.isNotEmpty
                              ? contactName[0].toUpperCase()
                              : 'P',
                          style: const TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.bold),
                        ),
                      ),
                      title: Text(
                        contactName,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                      subtitle: Text(
                        lastMsg['content']?.toString() ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: unreadCount > 0
                              ? AppColors.textPrimary
                              : AppColors.textSecondary,
                          fontWeight: unreadCount > 0
                              ? FontWeight.w600
                              : FontWeight.normal,
                        ),
                      ),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          if (date != null)
                            Text(
                              DateFormat('dd/MM HH:mm').format(date),
                              style: const TextStyle(
                                  fontSize: 11, color: AppColors.textHint),
                            ),
                          if (unreadCount > 0) ...[
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 7, vertical: 2),
                              decoration: const BoxDecoration(
                                color: AppColors.primary,
                                shape: BoxShape.circle,
                              ),
                              child: Text(
                                '$unreadCount',
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                );
              },
              loading: () => const Center(
                  child: Padding(
                padding: EdgeInsets.all(24.0),
                child: CircularProgressIndicator(color: AppColors.primary),
              )),
              error: (err, _) => const Center(
                  child: Padding(
                padding: EdgeInsets.all(24.0),
                child: Text(
                  'Impossible de charger les discussions. Vérifiez votre connexion puis réessayez.',
                  textAlign: TextAlign.center,
                  style:
                      TextStyle(color: AppColors.textSecondary, fontSize: 14),
                ),
              )),
            ),
          ],
        ),
      ),
    );
  }
}
