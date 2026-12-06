import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;
import '../config/api_config.dart';
import 'token_storage_service.dart';
import '../../shared/models/app_notification.dart';

class NotificationRealtimeMutation {
  final String kind; // 'read', 'all_read', 'deleted', 'deleted_all'
  final String? notificationId;
  final int? unreadCount;

  const NotificationRealtimeMutation({
    required this.kind,
    this.notificationId,
    this.unreadCount,
  });
}

/// Service Socket.io temps réel reliant l'app Flutter au backend Node.js / MongoDB.
class RealtimeNotificationService {
  static final RealtimeNotificationService _instance =
      RealtimeNotificationService._internal();
  factory RealtimeNotificationService() => _instance;

  RealtimeNotificationService._internal();

  /// Permet de désactiver la connexion TCP réelle dans les tests unitaires/widgets.
  bool socketConnectionEnabled = true;

  io.Socket? _socket;
  String? _activeToken;
  int? _latestUnreadCount;

  final _newNotificationController =
      StreamController<AppNotification>.broadcast();
  final _unreadCountController = StreamController<int>.broadcast();
  final _mutationController =
      StreamController<NotificationRealtimeMutation>.broadcast();
  final _newMessageController =
      StreamController<Map<String, dynamic>>.broadcast();

  Stream<AppNotification> get onNewNotification =>
      _newNotificationController.stream;
  Stream<int> get onUnreadCount => _unreadCountController.stream;
  Stream<NotificationRealtimeMutation> get onMutation =>
      _mutationController.stream;
  Stream<Map<String, dynamic>> get onNewMessage =>
      _newMessageController.stream;

  int? get latestUnreadCount => _latestUnreadCount;
  bool get isConnected => _socket?.connected == true;

  Future<void> connect({String? token, String? overrideUrl}) async {
    if (!socketConnectionEnabled) return;
    try {
      final bindingName = WidgetsBinding.instance.runtimeType.toString();
      if (bindingName.contains('Test')) {
        return;
      }

      final resolvedToken = token ?? await TokenStorageService.getToken();
      if (resolvedToken == null || resolvedToken.isEmpty) {
        disconnect();
        return;
      }

      if (_socket != null && _activeToken == resolvedToken) {
        if (_socket!.disconnected) {
          _socket!.connect();
        }
        return;
      }

      disconnect();
      _activeToken = resolvedToken;

      final baseUrl = (overrideUrl ?? ApiConfig.baseUrl).replaceAll(RegExp(r'/+$'), '');
      if (baseUrl.isEmpty) return;
      final socket = io.io(
        baseUrl,
        io.OptionBuilder()
            .setTransports(['websocket', 'polling'])
            .setAuth({'token': resolvedToken})
            .enableReconnection()
            .setReconnectionAttempts(999)
            .setReconnectionDelay(2500)
            .disableAutoConnect()
            .build(),
      );

      socket.onConnect((_) {
        if (kDebugMode) {
          debugPrint('🔌 [Socket.io] Connecté au serveur temps réel CoVaDeS');
        }
        socket.emit('notifications:sync');
      });

      socket.on('notification:new', (raw) {
        final payload = _asStringMap(raw);
        if (payload == null) return;

        final notifRaw = payload['notification'] ?? payload;
        final notifMap = _asStringMap(notifRaw);
        if (notifMap != null) {
          final notif = AppNotification.fromJson(notifMap);
          _newNotificationController.add(notif);
        }

        final count = _parseUnreadCount(payload['unreadCount']);
        if (count != null) {
          _latestUnreadCount = count;
          _unreadCountController.add(count);
        }
      });

      socket.on('notification:unread_count', (raw) {
        final payload = _asStringMap(raw);
        final count = _parseUnreadCount(payload?['unreadCount'] ?? payload?['count'] ?? raw);
        if (count != null) {
          _latestUnreadCount = count;
          _unreadCountController.add(count);
        }
      });

      socket.on('notification:read', (raw) {
        final payload = _asStringMap(raw);
        final count = _parseUnreadCount(payload?['unreadCount']);
        if (count != null) {
          _latestUnreadCount = count;
          _unreadCountController.add(count);
        }
        _mutationController.add(
          NotificationRealtimeMutation(
            kind: 'read',
            notificationId: payload?['notificationId']?.toString(),
            unreadCount: count,
          ),
        );
      });

      socket.on('notification:all_read', (raw) {
        _latestUnreadCount = 0;
        _unreadCountController.add(0);
        _mutationController.add(
          const NotificationRealtimeMutation(kind: 'all_read', unreadCount: 0),
        );
      });

      socket.on('notification:deleted', (raw) {
        final payload = _asStringMap(raw);
        final count = _parseUnreadCount(payload?['unreadCount']);
        if (count != null) {
          _latestUnreadCount = count;
          _unreadCountController.add(count);
        }
        _mutationController.add(
          NotificationRealtimeMutation(
            kind: 'deleted',
            notificationId: payload?['notificationId']?.toString(),
            unreadCount: count,
          ),
        );
      });

      socket.on('notification:deleted_all', (raw) {
        _latestUnreadCount = 0;
        _unreadCountController.add(0);
        _mutationController.add(
          const NotificationRealtimeMutation(kind: 'deleted_all', unreadCount: 0),
        );
      });

      socket.on('message:new', (raw) {
        final payload = _asStringMap(raw);
        if (payload != null) {
          _newMessageController.add(payload);
        }
      });

      socket.onConnectError((err) {
        if (kDebugMode) {
          debugPrint('⚠️ [Socket.io] Erreur de connexion : $err');
        }
      });

      _socket = socket;
      socket.connect();
    } catch (e) {
      if (kDebugMode) {
        debugPrint('⚠️ [Socket.io] Initialisation ignorée : $e');
      }
    }
  }

  void requestSync() {
    if (_socket?.connected == true) {
      _socket!.emit('notifications:sync');
    }
  }

  void disconnect() {
    _activeToken = null;
    _latestUnreadCount = null;
    if (_socket != null) {
      try {
        _socket!.clearListeners();
        _socket!.disconnect();
        _socket!.dispose();
      } catch (_) {}
      _socket = null;
    }
  }

  /// Helpers de test pour simuler la réception temps réel sans socket réseau.
  @visibleForTesting
  void emitTestNotification(AppNotification notification, {int? unreadCount}) {
    _newNotificationController.add(notification);
    if (unreadCount != null) {
      _latestUnreadCount = unreadCount;
      _unreadCountController.add(unreadCount);
    }
  }

  @visibleForTesting
  void emitTestUnreadCount(int unreadCount) {
    _latestUnreadCount = unreadCount;
    _unreadCountController.add(unreadCount);
  }

  @visibleForTesting
  void emitTestMutation(NotificationRealtimeMutation mutation) {
    if (mutation.unreadCount != null) {
      _latestUnreadCount = mutation.unreadCount;
      _unreadCountController.add(mutation.unreadCount!);
    }
    _mutationController.add(mutation);
  }

  Map<String, dynamic>? _asStringMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) {
      return value.map((k, v) => MapEntry(k.toString(), v));
    }
    return null;
  }

  int? _parseUnreadCount(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }
}
