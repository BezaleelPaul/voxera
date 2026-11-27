import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:frontend/main.dart';
import 'package:frontend/providers/profile_provider.dart';
import 'package:frontend/screens/aac_board_screen.dart';
import 'package:frontend/screens/home_dashboard_screen.dart';
import 'package:frontend/screens/push_to_talk_screen.dart';

void main() {
  testWidgets('VOXERA App initial render test', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: const VoxeraApp(),
      ),
    );

    await tester.pump();
    expect(find.text('VOXERA'), findsOneWidget);

    // Fast-forward past the splash timer
    await tester.pump(const Duration(milliseconds: 2000));
    await tester.pumpAndSettle();
  });

  testWidgets('HomeDashboardScreen renders bento tools and floating dock', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: const MaterialApp(home: HomeDashboardScreen()),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.text('VOXERA'), findsOneWidget);
    expect(find.text('One Room. Four Modalities.'), findsOneWidget);
    expect(find.text('Multimodal Access Tools'), findsOneWidget);
    expect(find.text('Push-to-Talk'), findsOneWidget);
    expect(find.text('AAC Board'), findsOneWidget);
    expect(find.text('Instant Spoken Phrases'), findsOneWidget);
  });

  testWidgets('AACBoardScreen composes symbols into sentence strip', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: const MaterialApp(home: AACBoardScreen()),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.text('AAC Symbol Board'), findsOneWidget);
    expect(find.text('Sentence Composer'), findsOneWidget);

    await tester.tap(find.text('Water'));
    await tester.pumpAndSettle();
    expect(find.text('Speak Now'), findsOneWidget);
    expect(find.text('Send to Room'), findsOneWidget);
  });

  testWidgets('PushToTalkScreen renders voice orb and quick dialect demos', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: const MaterialApp(home: PushToTalkScreen()),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.text('Push-to-Talk Voice Bridge'), findsOneWidget);
    expect(find.text('HOLD TO SPEAK'), findsOneWidget);
    expect(find.text('Quick Dialect Demos (Tap to Test)'), findsOneWidget);
  });
}
