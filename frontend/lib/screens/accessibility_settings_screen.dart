import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme/app_theme.dart';
import '../providers/profile_provider.dart';

class AccessibilitySettingsScreen extends ConsumerWidget {
  const AccessibilitySettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Accessibility Preferences')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // High Contrast Mode
          Card(
            child: SwitchListTile(
              secondary: const Icon(Icons.contrast, color: AppTheme.primaryTeal),
              title: const Text('High Contrast Theme', style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: const Text('Black & yellow high-visibility colors for visual impairment'),
              value: profile.highContrast,
              onChanged: (val) {
                ref.read(profileProvider.notifier).setHighContrast(val);
              },
            ),
          ),
          const SizedBox(height: 12),

          // Text Size Scaling
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.format_size, color: AppTheme.primaryTeal),
                      const SizedBox(width: 12),
                      const Text('Text Size Scaling', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      const Spacer(),
                      Text('${(profile.textScale * 100).toInt()}%', style: const TextStyle(fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Slider(
                    value: profile.textScale,
                    min: 0.85,
                    max: 1.6,
                    divisions: 5,
                    label: '${(profile.textScale * 100).toInt()}%',
                    onChanged: (val) {
                      ref.read(profileProvider.notifier).setTextScale(val);
                    },
                  ),
                  Center(
                    child: Text(
                      'Preview: Every voice matters.',
                      style: TextStyle(fontSize: 16 * profile.textScale, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Switch Scanning Speed
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.timer, color: AppTheme.primaryTeal),
                      const SizedBox(width: 12),
                      const Text('Switch Scan Cadence', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      const Spacer(),
                      Text('${(profile.scanningSpeedMs / 1000).toStringAsFixed(1)}s', style: const TextStyle(fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Slider(
                    value: profile.scanningSpeedMs.toDouble(),
                    min: 800,
                    max: 3000,
                    divisions: 11,
                    onChanged: (val) {
                      ref.read(profileProvider.notifier).setScanningSpeed(val.toInt());
                    },
                  ),
                  const Text(
                    'Time spent highlighting each AAC button before moving to the next during switch scanning.',
                    style: TextStyle(fontSize: 12, color: Color(0xFF4A4A43)),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Audio & Haptic Feedback Info
          Card(
            child: ListTile(
              leading: const Icon(Icons.vibration, color: AppTheme.primaryTeal),
              title: const Text('Touch & Sensory Feedback', style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: const Text('Auditory confirmation on symbol selection enabled'),
              trailing: const Icon(Icons.check, color: Colors.green),
            ),
          ),
        ],
      ),
    );
  }
}
