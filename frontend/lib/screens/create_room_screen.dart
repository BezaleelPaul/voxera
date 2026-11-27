import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/room_provider.dart';

class CreateRoomScreen extends ConsumerStatefulWidget {
  const CreateRoomScreen({super.key});

  @override
  ConsumerState<CreateRoomScreen> createState() => _CreateRoomScreenState();
}

class _CreateRoomScreenState extends ConsumerState<CreateRoomScreen> {
  final _roomNameController = TextEditingController(text: 'Inclusion Hub');
  bool _submitting = false;

  @override
  void dispose() {
    _roomNameController.dispose();
    super.dispose();
  }

  Future<void> _handleCreate() async {
    final name = _roomNameController.text.trim();
    if (name.isEmpty) return;

    setState(() => _submitting = true);
    await ref.read(roomProvider.notifier).createAndJoinRoom(name);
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
      appBar: AppBar(title: const Text('Create Conversation Room')),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Start an Adaptive Conversation Room',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Anyone joining this room will automatically receive messages converted to their preferred language and accessibility modality.',
              style: TextStyle(fontSize: 14, color: Color(0xFF4A4A43)),
            ),
            const SizedBox(height: 28),
            TextField(
              controller: _roomNameController,
              decoration: const InputDecoration(
                labelText: 'Room Name',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.meeting_room),
              ),
            ),
            const Spacer(),
            SizedBox(
              height: 54,
              child: ElevatedButton(
                onPressed: _submitting ? null : _handleCreate,
                child: _submitting
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('Create & Enter Room'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
