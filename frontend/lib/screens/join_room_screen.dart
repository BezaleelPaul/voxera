import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/room_provider.dart';

class JoinRoomScreen extends ConsumerStatefulWidget {
  const JoinRoomScreen({super.key});

  @override
  ConsumerState<JoinRoomScreen> createState() => _JoinRoomScreenState();
}

class _JoinRoomScreenState extends ConsumerState<JoinRoomScreen> {
  final _roomIdController = TextEditingController(text: 'demo-room-1');
  bool _submitting = false;

  @override
  void dispose() {
    _roomIdController.dispose();
    super.dispose();
  }

  Future<void> _handleJoin() async {
    final roomId = _roomIdController.text.trim();
    if (roomId.isEmpty) return;

    setState(() => _submitting = true);
    await ref.read(roomProvider.notifier).joinExistingRoom(roomId);
    setState(() => _submitting = false);

    if (mounted) {
      final roomState = ref.read(roomProvider);
      if (roomState.room != null) {
        context.pushReplacement('/conversation');
      } else if (roomState.errorMessage != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${roomState.errorMessage}')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Join Room')),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Enter Room Identifier',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Join an ongoing conversation with friends, interpreters, or caregivers.',
              style: TextStyle(fontSize: 14, color: Color(0xFF4A4A43)),
            ),
            const SizedBox(height: 28),
            TextField(
              controller: _roomIdController,
              decoration: const InputDecoration(
                labelText: 'Room ID',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.vpn_key),
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              children: [
                ActionChip(
                  label: const Text('demo-room-1'),
                  onPressed: () => _roomIdController.text = 'demo-room-1',
                ),
              ],
            ),
            const Spacer(),
            SizedBox(
              height: 54,
              child: ElevatedButton(
                onPressed: _submitting ? null : _handleJoin,
                child: _submitting
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('Join Conversation'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
