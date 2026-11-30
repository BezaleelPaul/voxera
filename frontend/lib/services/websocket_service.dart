import 'dart:convert';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../core/constants/app_constants.dart';
import '../models/canonical_message.dart';

typedef MessageCallback = void Function(CanonicalMessage message);

class WebSocketService {
  WebSocketChannel? _channel;
  MessageCallback? onMessageReceived;

  bool get isConnected => _channel != null;

  void connect({
    required String roomId,
    required String userId,
    required MessageCallback onMessage,
  }) {
    disconnect();
    onMessageReceived = onMessage;

    final configuredBase = AppConstants.wsBaseUrl.trim();
    final wsBase = configuredBase.isNotEmpty
        ? configuredBase
        : Uri.base.replace(scheme: Uri.base.scheme == 'https' ? 'wss' : 'ws').origin;
    final normalizedBase = wsBase.endsWith('/') ? wsBase.substring(0, wsBase.length - 1) : wsBase;
    final wsUri = Uri.parse('$normalizedBase/ws/rooms/$roomId/$userId');
    try {
      _channel = WebSocketChannel.connect(wsUri);
      _channel?.stream.listen(
        (data) {
          try {
            final jsonMap = jsonDecode(data);
            if (jsonMap.containsKey('id') && jsonMap.containsKey('recipient_payloads')) {
              final message = CanonicalMessage.fromJson(jsonMap);
              onMessageReceived?.call(message);
            }
          } catch (_) {
            // Ignore non-message frames such as ping/pong.
          }
        },
        onError: (_) {
          _channel = null;
        },
        onDone: () {
          _channel = null;
        },
      );
    } catch (_) {
      _channel = null;
    }
  }

  void sendMessage({
    required String rawContent,
    required String sourceLanguage,
    required String sourceModality,
    List<String> aacSymbols = const [],
  }) {
    if (_channel == null) return;
    final payload = {
      'raw_content': rawContent,
      'source_language': sourceLanguage,
      'source_modality': sourceModality,
      'aac_symbols': aacSymbols,
      'is_confirmed': true,
      'confidence_score': 1.0,
    };
    try {
      _channel!.sink.add(jsonEncode(payload));
    } catch (_) {
      _channel = null;
    }
  }

  void disconnect() {
    _channel?.sink.close();
    _channel = null;
  }
}
