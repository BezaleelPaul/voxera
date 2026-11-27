import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/constants/app_constants.dart';
import '../core/theme/app_theme.dart';
import '../providers/profile_provider.dart';

class UserProfileScreen extends ConsumerWidget {
  const UserProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Your Communication Profile')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: CircleAvatar(
              radius: 44,
              backgroundColor: AppTheme.primaryTeal,
              child: Text(
                profile.displayName.isNotEmpty ? profile.displayName[0].toUpperCase() : 'U',
                style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: Text(profile.displayName, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
          ),
          Center(
            child: Text('User ID: ${profile.userId}', style: const TextStyle(fontSize: 12, color: Color(0xFF4A4A43))),
          ),
          const SizedBox(height: 24),

          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.language, color: AppTheme.primaryTeal),
                  title: const Text('Preferred Language'),
                  subtitle: Text(AppConstants.supportedLanguages[profile.preferredLanguage] ?? profile.preferredLanguage),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () => context.push('/language'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.input, color: AppTheme.secondaryIndigo),
                  title: const Text('Input Modality'),
                  subtitle: Text(AppConstants.inputModalities[profile.inputMethod] ?? profile.inputMethod),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () => context.push('/profile-setup'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.output, color: AppTheme.accentAmber),
                  title: const Text('Output Modality'),
                  subtitle: Text(AppConstants.outputModalities[profile.outputMethod] ?? profile.outputMethod),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () => context.push('/profile-setup'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.accessibility, color: Colors.purple),
                  title: const Text('Accessibility Settings'),
                  subtitle: Text('High Contrast: ${profile.highContrast ? "ON" : "OFF"} • Scale: ${(profile.textScale * 100).toInt()}%'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () => context.push('/accessibility'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
