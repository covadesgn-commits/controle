class ChatMessage {
  final String id;
  final String senderId;
  final String senderName;
  final String receiverId;
  final String receiverName;
  final String content;
  final DateTime createdAt;
  final bool isRead;

  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.receiverId,
    required this.receiverName,
    required this.content,
    required this.createdAt,
    this.isRead = false,
  });

  String get recipientId => receiverId;
  String get recipientName => receiverName;

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    final senderObj = json['sender'];
    final receiverObj = json['receiver'] ?? json['recipient'];

    String sId = '';
    String sName = 'Expéditeur';
    if (senderObj is Map) {
      sId = (senderObj['_id'] ?? senderObj['id'] ?? '').toString();
      sName = (senderObj['name'] ?? 'Expéditeur').toString();
    } else if (senderObj is String) {
      sId = senderObj;
    }

    String rId = '';
    String rName = 'Destinataire';
    if (receiverObj is Map) {
      rId = (receiverObj['_id'] ?? receiverObj['id'] ?? '').toString();
      rName = (receiverObj['name'] ?? 'Destinataire').toString();
    } else if (receiverObj is String) {
      rId = receiverObj;
    }

    return ChatMessage(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      senderId: sId,
      senderName: sName,
      receiverId: rId,
      receiverName: rName,
      content: json['content']?.toString() ?? '',
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
      isRead: json['read'] == true || json['isRead'] == true,
    );
  }
}
