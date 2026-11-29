import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/constants/app_constants.dart';
import '../core/theme/app_theme.dart';
import '../providers/profile_provider.dart';

class ProfileSetupScreen extends ConsumerStatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  ConsumerState<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends ConsumerState<ProfileSetupScreen> {
  late TextEditingController _nameController;

  @override
  void initState() {
    super.initState();
    final profile = ref.read(profileProvider);
    _nameController = TextEditingController(text: profile.displayName);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Communication Profile')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'How do you communicate?',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'VOXERA adapts the room experience to match your exact input and output needs.',
              style: TextStyle(fontSize: 15, color: Color(0xFF4A4A43)),
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Your Name / Display Name',
                prefixIcon: Icon(Icons.person),
                border: OutlineInputBorder(),
              ),
              onChanged: (val) {
                ref.read(profileProvider.notifier).updateProfile(
                      profile.copyWith(displayName: val.trim()),
                    );
              },
            ),
            const SizedBox(height: 28),
            const Text(
              'Preferred Input Method (How you express)',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            RadioGroup<String>(
              groupValue: profile.inputMethod,
              onChanged: (val) {
                if (val != null) {
                  ref.read(profileProvider.notifier).setInputMethod(val);
                }
              },
              child: Column(
                children: AppConstants.inputModalities.entries.map((e) {
                  return RadioListTile<String>(
                    value: e.key,
                    title: Text(e.value, style: const TextStyle(fontWeight: FontWeight.w600)),
                    activeColor: AppTheme.primaryTeal,
                  );
                }).toList(),
              ),
            ),
            const Divider(height: 32),
            const Text(
              'Preferred Output Method (How you receive)',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            RadioGroup<String>(
              groupValue: profile.outputMethod,
              onChanged: (val) {
                if (val != null) {
                  ref.read(profileProvider.notifier).setOutputMethod(val);
                }
              },
              child: Column(
                children: AppConstants.outputModalities.entries.map((e) {
                  return RadioListTile<String>(
                    value: e.key,
                    title: Text(e.value, style: const TextStyle(fontWeight: FontWeight.w600)),
                    activeColor: AppTheme.primaryTeal,
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 32),
            SizedBox(
              height: 54,
              child: ElevatedButton(
                onPressed: () => context.go('/dashboard'),
                child: const Text('Save Profile & Enter VOXERA'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
