import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme/app_theme.dart';
import '../providers/profile_provider.dart';
import '../providers/switch_scanning_provider.dart';
import '../providers/room_provider.dart';

class AlternativeAccessScreen extends ConsumerStatefulWidget {
  const AlternativeAccessScreen({super.key});

  @override
  ConsumerState<AlternativeAccessScreen> createState() => _AlternativeAccessScreenState();
}

class _AlternativeAccessScreenState extends ConsumerState<AlternativeAccessScreen> {
  final List<Map<String, dynamic>> _quickActions = [
    {'label': 'I need water', 'kn': 'ನನಗೆ ನೀರು ಬೇಕು', 'icon': Icons.water_drop, 'color': Colors.blue},
    {'label': 'I need food', 'kn': 'ನನಗೆ ಊಟ ಬೇಕು', 'icon': Icons.restaurant, 'color': Colors.orange},
    {'label': 'I need help', 'kn': 'ನನಗೆ ಸಹಾಯ ಬೇಕು', 'icon': Icons.front_hand, 'color': Colors.red},
    {'label': 'I am in pain', 'kn': 'ನನಗೆ ನೋವಾಗುತ್ತಿದೆ', 'icon': Icons.healing, 'color': Colors.deepOrange},
    {'label': 'Yes', 'kn': 'ಹೌದು', 'icon': Icons.check_circle, 'color': Colors.green},
    {'label': 'No', 'kn': 'ಇಲ್ಲ', 'icon': Icons.cancel, 'color': Colors.purple},
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final scanSpeedMs = ref.read(profileProvider).scanningSpeedMs;
      ref.read(switchScanningProvider.notifier).configure(
        totalItems: _quickActions.length,
        speedMs: scanSpeedMs,
      );
      ref.read(switchScanningProvider.notifier).startScanning();
    });
  }

  void _onSwitchTriggered() async {
    final scanState = ref.read(switchScanningProvider);
    final selectedItem = _quickActions[scanState.currentIndex];

    // Announce choice
    ref.read(ttsServiceProvider).speak(selectedItem['label']);

    // Send to room
    await ref.read(roomProvider.notifier).sendMessage(
      rawContent: selectedItem['label'],
      sourceLanguage: 'en',
      sourceModality: 'switch',
    );

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Switch Selected: "${selectedItem['label']}" — Sent to room!'),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final scanState = ref.watch(switchScanningProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Alternative Access (Switch Scan)'),
      ),
      body: Column(
        children: [
          // Header explanation
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.deepOrange.withValues(alpha: 0.08),
            child: Row(
              children: [
                const Icon(Icons.alt_route, color: Colors.deepOrange, size: 28),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Automatic sequential scanning highlights each phrase. Press anywhere or trigger your switch button when the desired phrase is highlighted.',
                    style: TextStyle(fontSize: 13, height: 1.4),
                  ),
                ),
              ],
            ),
          ),

          // Scanning Speed Slider
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              children: [
                const Text('Scan Speed: ', style: TextStyle(fontWeight: FontWeight.bold)),
                Expanded(
                  child: Slider(
                    value: scanState.speedMs.toDouble(),
                    min: 800,
                    max: 2500,
                    divisions: 7,
                    label: '${(scanState.speedMs / 1000).toStringAsFixed(1)}s',
                    onChanged: (val) {
                      ref.read(switchScanningProvider.notifier).setSpeed(val.toInt());
                    },
                  ),
                ),
                Text('${(scanState.speedMs / 1000).toStringAsFixed(1)}s'),
              ],
            ),
          ),

          // Switch Scannable Grid
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.all(16),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 14,
                mainAxisSpacing: 14,
                childAspectRatio: 1.25,
              ),
              itemCount: _quickActions.length,
              itemBuilder: (context, i) {
                final item = _quickActions[i];
                final isCurrent = scanState.isScanning && scanState.currentIndex == i;

                return AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  decoration: BoxDecoration(
                    color: isCurrent ? AppTheme.highContrastYellow : item['color'].withValues(alpha: 0.08),
                    border: Border.all(
                      color: isCurrent ? Colors.black : item['color'],
                      width: isCurrent ? 5 : 2,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: isCurrent
                        ? [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.3),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ]
                        : null,
                  ),
                  child: InkWell(
                    onTap: _onSwitchTriggered,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          item['icon'],
                          size: 40,
                          color: isCurrent ? Colors.black : item['color'],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          item['label'],
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: isCurrent ? Colors.black : null,
                          ),
                        ),
                        Text(
                          item['kn'],
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: isCurrent ? Colors.black87 : Colors.grey.shade700,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          // Large Physical Switch-Tap Trigger Bar
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 8, offset: const Offset(0, -3)),
              ],
            ),
            child: SafeArea(
              child: SizedBox(
                width: double.infinity,
                height: 72,
                child: ElevatedButton.icon(
                  onPressed: _onSwitchTriggered,
                  icon: const Icon(Icons.touch_app, size: 32),
                  label: const Text(
                    'TRIGGER SWITCH (TAP HERE)',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 1),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.deepOrange,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
