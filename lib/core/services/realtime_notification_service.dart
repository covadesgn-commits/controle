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
///
/// Correctifs phase 3 — blocage 5 (socket figé sur le token du démarrage) :
/// - `connect()` avec un nouveau token détruit d'abord l'ancien socket ET
///   son Manager (mis en cache par socket_io_client pour l'URL) : sinon le
///   Manager continue de retenter indéfiniment avec l'ancien token invalide.
/// - Un token rejeté par le serveur (`UNAUTHORIZED`) n'est pas une erreur
///   transitoire : la boucle de reconnexion est arrêtée aussitôt au lieu de
///   retenter 999 fois avec un token mort ; la prochaine connexion (login)
///   repart d'un socket neuf.
/// - Les appels concurrents à `connect()` sont sérialisés par époque : un
///   appel périmé ne peut plus écraser le socket créé par un appel plus
///   récent.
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

  /// Époque de la dernière demande de connexion : un `connect()` dont
  /// l'époque a été dépassée pendant un `await` s'interrompt sans rien
  /// toucher (il a été remplacé par un appel plus récent).
  int _connectEpoch = 0;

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
    final epoch = ++_connectEpoch;
    try {
      final bindingName = WidgetsBinding.instance.runtimeType.toString();
      if (bindingName.contains('Test')) {
        return;
      }

      final resolvedToken = token ?? await TokenStorageService.getToken();
      // Un connect() plus récent a démarré entre-temps : celui-ci est
      // périmé, il ne doit plus toucher au socket courant.
      if (epoch != _connectEpoch) return;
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

      // Nouveau token (login / changement de compte) : détruire l'ancien
      // socket et son Manager avant d'en créer un neuf, sinon l'ancien
      // Manager continue de retenter avec l'ancien token.
      _teardownSocket();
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
            .enableForceNew()
            .disableAutoConnect()
            .build(),
      );
      // Blocage 5 — socket_io_client renvoie le PREMIER socket cree pour
      // une URL sans chemin (test sameNamespace sur parsed.path='' vs
      // cle '/' dans nsps : jamais vrai), avec son auth d'origine. Sans
      // cette ligne, un login reussi represente quand meme le token
      // invalide du demarrage et le temps reel reste mort.
      socket.auth = {'token': resolvedToken};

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
        // Token rejeté par le serveur : ce n'est pas une erreur
        // transitoire, retenter avec le même token ne servira jamais.
        // On arrête la boucle ici ; un login ultérieur reconnectera
        // avec un token neuf. Sans cela, le socket retente en boucle
        // « UNAUTHORIZED: invalid token » et le temps réel est mort
        // pour toute la session.
        if (_isUnauthorizedError(err)) {
          if (kDebugMode) {
            debugPrint(
                '⛔ [Socket.io] Token rejeté par le serveur — boucle de reconnexion arrêtée.');
          }
          _teardownSocket();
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
    _connectEpoch++;
    _teardownSocket();
  }

  /// Détruit le socket courant et arrête la boucle de reconnexion de son
  /// Manager. Chaque étape est isolée dans son propre try/catch : si l'une
  /// échoue, les autres ont quand même lieu — un `disconnect()` qui lève
  /// ne doit plus laisser un vieux socket retenter avec un token mort.
  /// Le `Manager.disconnect()` explicite est indispensable : c'est le
  /// Manager (mis en cache par socket_io_client pour l'URL) qui porte le
  /// minuteur de reconnexion, et `Socket.disconnect()` seul ne l'arrête
  /// pas toujours.
  void _teardownSocket() {
    final socket = _socket;
    _socket = null;
    _activeToken = null;
    _latestUnreadCount = null;
    if (socket == null) return;
    try {
      socket.disconnect();
    } catch (_) {}
    try {
      socket.io.disconnect();
    } catch (_) {}
    try {
      socket.dispose();
    } catch (_) {}
  }

  /// Vrai quand l'erreur de connexion signifie « token rejeté » plutôt
  /// qu'un problème réseau transitoire.
  bool _isUnauthorizedError(dynamic err) {
    final text = err.toString().toUpperCase();
    return text.contains('UNAUTHORIZED') || text.contains('401');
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
