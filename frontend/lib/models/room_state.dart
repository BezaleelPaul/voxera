import 'communication_profile.dart';

class RoomState {
  final String roomId;
  final String name;
  final String createdAt;
  final Map<String, CommunicationProfile> participants;

  RoomState({
    required this.roomId,
    required this.name,
    required this.createdAt,
    required this.participants,
  });

  factory RoomState.fromJson(Map<String, dynamic> json) {
    final rawParticipants = json['participants'] as Map<String, dynamic>? ?? {};
    final mapped = <String, CommunicationProfile>{};
    rawParticipants.forEach((k, v) {
      mapped[k] = CommunicationProfile.fromJson(v as Map<String, dynamic>);
    });

    return RoomState(
      roomId: json['room_id'] ?? '',
      name: json['name'] ?? 'Room',
      createdAt: json['created_at'] ?? '',
      participants: mapped,
    );
  }
}
