import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/room_state.dart';
import '../models/canonical_message.dart';
import '../services/api_service.dart';
import '../services/websocket_service.dart';
import '../services/tts_service.dart';
import 'profile_provider.dart';

final apiServiceProvider = Provider<ApiService>((ref) => ApiService());
final webSocketServiceProvider = Provider<WebSocketService>((ref) => WebSocketService());
final ttsServiceProvider = Provider<TtsService>((ref) => TtsService());

class ActiveRoomState {
  final RoomState? room;
  final List<CanonicalMessage> messages;
  final bool isLoading;
  final String? errorMessage;

  ActiveRoomState({
    this.room,
    this.messages = const [],
    this.isLoading = false,
    this.errorMessage,
  });

  ActiveRoomState copyWith({
    RoomState? room,
    List<CanonicalMessage>? messages,
    bool? isLoading,
    String? errorMessage,
  }) {
    return ActiveRoomState(
      room: room ?? this.room,
      messages: messages ?? this.messages,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }
}

class RoomNotifier extends Notifier<ActiveRoomState> {
  ApiService get _api => ref.read(apiServiceProvider);
  WebSocketService get _ws => ref.read(webSocketServiceProvider);
  TtsService get _tts => ref.read(ttsServiceProvider);

  @override
  ActiveRoomState build() {
    return ActiveRoomState();
  }

  void updateMessages(List<CanonicalMessage> list) {
    state = state.copyWith(messages: list);
  }

  Future<void> createAndJoinRoom(String name) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final myProfile = ref.read(profileProvider);
      final room = await _api.createRoom(name, myProfile);
      state = state.copyWith(room: room, isLoading: false);
      _connectWebSocket(room.roomId, myProfile.userId);
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  Future<void> joinExistingRoom(String roomId) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final myProfile = ref.read(profileProvider);
      final room = await _api.joinRoom(roomId, myProfile);
      final history = await _api.getMessages(roomId);
      state = state.copyWith(room: room, messages: history, isLoading: false);
      _connectWebSocket(roomId, myProfile.userId);
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  void _connectWebSocket(String roomId, String userId) {
    _ws.connect(
      roomId: roomId,
      userId: userId,
      onMessage: (message) {
        final existingIdx = state.messages.indexWhere((m) => m.id == message.id);
        final updated = existingIdx >= 0
            ? [
                ...state.messages.sublist(0, existingIdx),
                message,
                ...state.messages.sublist(existingIdx + 1),
              ]
            : [...state.messages, message];
        state = state.copyWith(messages: updated);

        final myProfile = ref.read(profileProvider);
        if (existingIdx < 0 && message.recipientPayloads.containsKey(myProfile.userId)) {
          final payload = message.recipientPayloads[myProfile.userId]!;
          if (payload.audioTtsText.isNotEmpty && myProfile.outputMethod == 'speech_and_text') {
            _tts.speak(payload.audioTtsText, language: payload.targetLanguage);
          }
        }
      },
    );
  }

  Future<void> sendMessage({
    required String rawContent,
    required String sourceLanguage,
    required String sourceModality,
    List<String> aacSymbols = const [],
  }) async {
    if (state.room == null) return;
    final roomId = state.room!.roomId;
    final myProfile = ref.read(profileProvider);

    try {
      if (_ws.isConnected) {
        _ws.sendMessage(
          rawContent: rawContent,
          sourceLanguage: sourceLanguage,
          sourceModality: sourceModality,
          aacSymbols: aacSymbols,
        );
        return;
      }

      final canonical = await _api.postMessage(
        roomId: roomId,
        senderId: myProfile.userId,
        rawContent: rawContent,
        sourceLanguage: sourceLanguage,
        sourceModality: sourceModality,
        aacSymbols: aacSymbols,
      );

      if (!state.messages.any((m) => m.id == canonical.id)) {
        state = state.copyWith(messages: [...state.messages, canonical]);
      }
    } catch (e) {
      // Handled gracefully
    }
  }

  Future<void> confirmMessage(String messageId, {String? correctedText}) async {
    if (state.room == null) return;
    try {
      final updated = await _api.confirmMessage(
        roomId: state.room!.roomId,
        messageId: messageId,
        correctedText: correctedText,
      );
      final idx = state.messages.indexWhere((m) => m.id == updated.id);
      if (idx >= 0) {
        final list = [...state.messages];
        list[idx] = updated;
        state = state.copyWith(messages: list);
      }
    } catch (_) {
      // Handled gracefully
    }
  }

  Future<void> triggerEmergencySOS({String emergencyType = 'medical'}) async {
    if (state.room == null) return;
    final myProfile = ref.read(profileProvider);
    try {
      final canonical = await _api.triggerEmergencySOS(
        roomId: state.room!.roomId,
        senderId: myProfile.userId,
        sourceLanguage: myProfile.preferredLanguage,
        emergencyType: emergencyType,
      );
      if (!state.messages.any((m) => m.id == canonical.id)) {
        state = state.copyWith(messages: [...state.messages, canonical]);
      }
    } catch (_) {
      // Handled gracefully
    }
  }

  void leaveRoom() {
    final roomId = state.room?.roomId;
    final userId = ref.read(profileProvider).userId;
    _ws.disconnect();
    state = ActiveRoomState();
    if (roomId != null && userId.isNotEmpty) {
      _api.leaveRoom(roomId, userId);
    }
  }
}

final roomProvider = NotifierProvider<RoomNotifier, ActiveRoomState>(RoomNotifier.new);
