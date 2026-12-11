import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_colors.dart';
import '../../core/services/token_storage_service.dart';
import '../../core/utils/error_handler.dart';
import '../models/chat_message.dart';
import '../providers/chat_provider.dart';

class ChatScreen extends ConsumerStatefulWidget {
  final String contactId;
  final String contactName;
  final String? contactRole;

  const ChatScreen({
    super.key,
    required this.contactId,
    required this.contactName,
    this.contactRole,
  });

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isSending = false;
  String? _currentUserId;

  /// Identifiant du partenaire réellement affiché. Il vaut
  /// [widget.contactId] sauf si celui-ci désigne l'utilisateur courant
  /// (thread « soi-même », blocage V2 n°3) : dans ce cas on le déduit des
  /// messages chargés (l'autre participant du thread).
  late String _effectiveContactId;
  late String _effectiveContactName;

  /// Vrai quand le partenaire a été déduit des messages (le contact
  /// d'ouverture désignait l'utilisateur courant).
  bool _partnerResolved = false;

  /// Thread « soi-même » sans partenaire identifiable : l'envoi est
  /// désactivé et un message clair est affiché au lieu d'une erreur brute.
  bool get _isSelfThread =>
      _currentUserId != null &&
      _currentUserId!.isNotEmpty &&
      _effectiveContactId == _currentUserId;

  @override
  void initState() {
    super.initState();
    _effectiveContactId = widget.contactId;
    _effectiveContactName = widget.contactName;
    _loadUser();
    // Recharger le thread à chaque ouverture : sans cela, le thread d'un
    // compte précédent (même identifiant de contact) pouvait s'afficher
    // pour le compte courant.
    // NB : ref.invalidate() ne peut pas être appelé dans initState() — il
    // dépend du ProviderScope hérité, encore en cours d'initialisation
    // (écran rouge sinon) — on diffère donc après la première frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.invalidate(chatMessagesProvider(widget.contactId));
    });
  }

  Future<void> _loadUser() async {
    final userData = await TokenStorageService.getUserData();
    if (mounted && userData != null) {
      setState(() {
        _currentUserId = (userData['_id'] ?? userData['id'] ?? '').toString();
      });
    }
  }

  /// Si le thread a été ouvert avec l'identifiant de l'utilisateur courant,
  /// le vrai partenaire est l'autre participant des messages déjà chargés.
  void _maybeResolvePartner(List<ChatMessage> messages) {
    if (_currentUserId == null || _currentUserId!.isEmpty) return;
    if (_effectiveContactId != _currentUserId) return;
    for (final msg in messages) {
      String? partnerId;
      String? partnerName;
      if (msg.senderId.isNotEmpty && msg.senderId != _currentUserId) {
        partnerId = msg.senderId;
        partnerName = msg.senderName;
      } else if (msg.receiverId.isNotEmpty &&
          msg.receiverId != _currentUserId) {
        partnerId = msg.receiverId;
        partnerName = msg.receiverName;
      }
      if (partnerId != null) {
        setState(() {
          _effectiveContactId = partnerId!;
          _effectiveContactName = partnerName ?? _effectiveContactName;
          _partnerResolved = true;
        });
        break;
      }
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  /// Vrai si le message a été envoyé par l'utilisateur courant.
  ///
  /// L'ancienne version utilisait aussi le nom du contact
  /// (`senderName != contactName && receiverId == contactId`) : dès que le
  /// contact était l'utilisateur lui-même, TOUS les messages — y compris
  /// ceux du partenaire — étaient affichés à droite en vert (blocage V2
  /// n°3). La comparaison porte désormais uniquement sur les identifiants.
  bool _isMine(ChatMessage msg) {
    if (_currentUserId != null && _currentUserId!.isNotEmpty) {
      return msg.senderId == _currentUserId;
    }
    final partnerId = _effectiveContactId.isNotEmpty
        ? _effectiveContactId
        : widget.contactId;
    return msg.senderId != partnerId;
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text), backgroundColor: Colors.red),
    );
  }

  Future<void> _send() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _isSending) {
      if (text.isEmpty) {
        _showMessage('Écrivez un message avant de l\'envoyer.');
      }
      return;
    }

    // Garde-fou : ne jamais envoyer un message à soi-même.
    if (_isSelfThread || _effectiveContactId.isEmpty) {
      _showMessage(
        'Impossible d\'envoyer ce message. Retournez à la messagerie et choisissez un partenaire.',
      );
      return;
    }

    setState(() => _isSending = true);
    _messageController.clear();

    try {
      await ChatActions.sendMessage(
        ref: ref,
        receiverId: _effectiveContactId,
        content: text,
      );
      _scrollToBottom();
    } catch (e) {
      // Message français clair ; le message du serveur est affiché quand
      // il existe (ex. « Vous ne pouvez pas vous envoyer un message à
      // vous-meme, jamais l.exception brute.
      _showMessage(ErrorHandler.getErrorMessage(e));
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final messagesAsync =
        ref.watch(chatMessagesProvider(_effectiveContactId));

    // Scroll to bottom whenever messages update
    ref.listen(chatMessagesProvider(_effectiveContactId), (_, __) {
      _scrollToBottom();
    });

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 1,
        shadowColor: Colors.black.withValues(alpha: 0.05),
        foregroundColor: AppColors.textPrimary,
        titleSpacing: 0,
        title: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: AppColors.primary.withValues(alpha: 0.15),
              child: const Icon(Icons.business_outlined,
                  color: AppColors.primary, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _effectiveContactName,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  if (widget.contactRole != null)
                    Text(
                      widget.contactRole!.toUpperCase(),
                      style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600),
                    ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: AppColors.textSecondary),
            onPressed: () =>
                ref.invalidate(chatMessagesProvider(_effectiveContactId)),
            tooltip: 'Actualiser',
          ),
        ],
      ),
      body: Column(
        children: [
          if (_isSelfThread)
            Container(
              width: double.infinity,
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              color: const Color(0xFFFFF7E6),
              child: const Text(
                'Cette conversation n\'a pas pu être ouverte avec le bon partenaire. Retournez à la messagerie et choisissez un partenaire.',
                style: TextStyle(fontSize: 13, color: Color(0xFF7A5A00)),
              ),
            ),
          Expanded(
            child: messagesAsync.when(
              data: (messages) {
                if (_partnerResolved == false) {
                  WidgetsBinding.instance.addPostFrameCallback(
                      (_) => _maybeResolvePartner(messages));
                }
                if (messages.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.chat_bubble_outline_rounded,
                              size: 54, color: Colors.grey.shade400),
                          const SizedBox(height: 12),
                          Text(
                            'Démarrez la conversation avec $_effectiveContactName',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                fontSize: 15,
                                color: AppColors.textSecondary),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Échangez sur les volumes, la qualité et les délais de récupération.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                fontSize: 12, color: AppColors.textHint),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                WidgetsBinding.instance
                    .addPostFrameCallback((_) => _scrollToBottom());

                return ListView.builder(
                  controller: _scrollController,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final msg = messages[index];
                    final isMe = _isMine(msg);

                    return Align(
                      alignment:
                          isMe ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        constraints: BoxConstraints(
                            maxWidth:
                                MediaQuery.of(context).size.width * 0.78),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          color:
                              isMe ? AppColors.primary : Colors.white,
                          borderRadius: BorderRadius.only(
                            topLeft: const Radius.circular(18),
                            topRight: const Radius.circular(18),
                            bottomLeft: Radius.circular(isMe ? 18 : 4),
                            bottomRight: Radius.circular(isMe ? 4 : 18),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.04),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: isMe
                              ? CrossAxisAlignment.end
                              : CrossAxisAlignment.start,
                          children: [
                            Text(
                              msg.content,
                              style: TextStyle(
                                color: isMe
                                    ? Colors.white
                                    : AppColors.textPrimary,
                                fontSize: 14.5,
                                height: 1.35,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              DateFormat('HH:mm').format(msg.createdAt),
                              style: TextStyle(
                                fontSize: 10.5,
                                color: isMe
                                    ? Colors.white70
                                    : AppColors.textHint,
                              ),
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
              error: (err, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(32.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'Impossible de charger les messages. Vérifiez votre connexion puis réessayez.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 14, color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () => ref.invalidate(
                            chatMessagesProvider(_effectiveContactId)),
                        child: const Text('Réessayer'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, -3),
                ),
              ],
            ),
            child: SafeArea(
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        hintText: 'Écrire un message...',
                        hintStyle: const TextStyle(
                            fontSize: 14, color: AppColors.textHint),
                        filled: true,
                        fillColor: const Color(0xFFF1F5F9),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      onSubmitted: (_) => _send(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      icon: _isSending
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                  color: Colors.white, strokeWidth: 2))
                          : const Icon(Icons.send_rounded,
                              color: Colors.white, size: 20),
                      onPressed:
                          (_isSending || _isSelfThread) ? null : _send,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
