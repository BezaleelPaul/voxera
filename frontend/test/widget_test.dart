import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:frontend/main.dart';
import 'package:frontend/providers/profile_provider.dart';
import 'package:frontend/routes/app_router.dart';
import 'package:frontend/screens/aac_board_screen.dart';
import 'package:frontend/screens/bharat_tracks_screen.dart';
import 'package:frontend/screens/home_dashboard_screen.dart';
import 'package:frontend/screens/offline_phrasebook_screen.dart';
import 'package:frontend/screens/push_to_talk_screen.dart';
import 'package:frontend/screens/sign_language_screen.dart';
import 'package:frontend/screens/splash_screen.dart';

void main() {
  // appRouter is a process-wide singleton; return it to the splash route
  // before each test so app-level tests do not inherit the previous route.
  setUp(() {
    appRouter.go('/');
  });

  testWidgets('VOXERA App initial render test', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    SplashScreen.healthCheckOverride = () async => true;
    addTearDown(() => SplashScreen.healthCheckOverride = null);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const VoxeraApp(),
      ),
    );

    await tester.pump();
    expect(find.text('VOXERA'), findsOneWidget);

    // Fast-forward past the splash timer
    await tester.pump(const Duration(milliseconds: 2000));
    await tester.pump(const Duration(milliseconds: 400));

    // The single-screen console is the landing experience.
    expect(
      find.text('Everything you say lands here', skipOffstage: false),
      findsOneWidget,
    );
  });

  testWidgets(
    'SplashScreen shows staged cold-start messages while the server wakes',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      var checks = 0;
      SplashScreen.healthCheckOverride = () async {
        checks++;
        // Simulate a Render free instance that needs several attempts.
        return checks >= 8;
      };
      SplashScreen.readinessTimeout = const Duration(seconds: 120);
      addTearDown(() {
        SplashScreen.healthCheckOverride = null;
        SplashScreen.readinessTimeout = const Duration(seconds: 120);
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: const VoxeraApp(),
        ),
      );
      await tester.pump();

      expect(find.text('Contacting VOXERA…'), findsOneWidget);

      await tester.pump(const Duration(seconds: 4));
      expect(find.textContaining('Waking the server'), findsOneWidget);
      expect(find.text('WAKING SERVER'), findsOneWidget);

      await tester.pump(const Duration(seconds: 10));
      expect(
        find.textContaining('Loading Kannada and English'),
        findsOneWidget,
      );
      expect(find.text('LOADING VOICE MODEL'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);

      // Attempts at 0/3/6/.../21s: the success lands on the eighth check.
      await tester.pump(const Duration(seconds: 8));
      await tester.pump(const Duration(seconds: 1));

      expect(
        find.text('Everything you say lands here', skipOffstage: false),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'SplashScreen offers retry when the server never becomes ready',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      SplashScreen.healthCheckOverride = () async => false;
      SplashScreen.readinessTimeout = const Duration(seconds: 6);
      addTearDown(() {
        SplashScreen.healthCheckOverride = null;
        SplashScreen.readinessTimeout = const Duration(seconds: 120);
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: const VoxeraApp(),
        ),
      );
      await tester.pump();

      await tester.pump(const Duration(seconds: 7));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('STILL WAKING'), findsOneWidget);
      expect(find.textContaining('Still waking VOXERA'), findsOneWidget);
      expect(find.text('Retry now'), findsOneWidget);

      SplashScreen.healthCheckOverride = () async => true;
      await tester.tap(find.text('Retry now'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pump(const Duration(seconds: 1));

      expect(
        find.text('Everything you say lands here', skipOffstage: false),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'SplashScreen recovers automatically after a slow wake',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      var checks = 0;
      SplashScreen.healthCheckOverride = () async {
        checks++;
        return checks >= 4;
      };
      SplashScreen.readinessTimeout = const Duration(seconds: 6);
      addTearDown(() {
        SplashScreen.healthCheckOverride = null;
        SplashScreen.readinessTimeout = const Duration(seconds: 90);
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: const VoxeraApp(),
        ),
      );
      await tester.pump();

      await tester.pump(const Duration(seconds: 7));
      expect(find.text('STILL WAKING'), findsOneWidget);

      // No tap: the next background poll at 9s succeeds.
      await tester.pump(const Duration(seconds: 4));
      await tester.pump(const Duration(seconds: 1));

      expect(
        find.text('Everything you say lands here', skipOffstage: false),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'HomeDashboardScreen shows essential mic first and hides secondary tools until expanded',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: const MaterialApp(home: HomeDashboardScreen()),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.text('VOXERA'), findsOneWidget);
      expect(find.text('HOLD TO SPEAK'), findsOneWidget);
      expect(find.text('More Tools & Rooms'), findsOneWidget);
      // Secondary tools are hidden by default (progressive disclosure)
      expect(find.text('Multimodal Access Tools'), findsNothing);

      // Tap to expand secondary tools and rooms
      await tester.tap(find.text('More Tools & Rooms'));
      await tester.pumpAndSettle();
      expect(find.text('One Room. Four Modalities.'), findsOneWidget);
      expect(find.text('Multimodal Access Tools'), findsOneWidget);
      expect(find.text('Push-to-Talk'), findsOneWidget);
      expect(find.text('AAC Board'), findsOneWidget);
      expect(find.text('Instant Spoken Phrases'), findsOneWidget);
    },
  );

  testWidgets('AACBoardScreen composes symbols into sentence strip', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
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

  testWidgets('PushToTalkScreen renders voice orb and quick dialect demos', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const MaterialApp(home: PushToTalkScreen()),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.text('Push-to-Talk Voice Bridge'), findsOneWidget);
    expect(find.text('HOLD TO SPEAK'), findsOneWidget);
    expect(find.text('Quick Dialect Demos (Tap to Test)'), findsOneWidget);
  });

  testWidgets('BharatTracksScreen renders 5 Bharat voice tracks', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const MaterialApp(home: BharatTracksScreen()),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.text('VOXERA · Voice-first India'), findsOneWidget);
    expect(find.text('Civic Services'), findsOneWidget);
    expect(find.text('Run Wispr Voice Flow & Extract Action'), findsOneWidget);
  });

  testWidgets('BharatTracksScreen explains the typed fallback and sample', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const MaterialApp(home: BharatTracksScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Microphone is optional'),
      findsOneWidget,
    );
    expect(find.textContaining('sample transcript below'), findsOneWidget);
    expect(
      find.text('Run Wispr Voice Flow & Extract Action'),
      findsOneWidget,
    );
  });

  testWidgets('SignLanguageScreen renders ISL dictionary header and search', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const MaterialApp(home: SignLanguageScreen()),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('OfflinePhrasebookScreen renders phrasebook UI', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const MaterialApp(home: OfflinePhrasebookScreen()),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.text('22-Language Offline Phrasebook'), findsOneWidget);
  });

  testWidgets('PushToTalkScreen supports Auto-Speak toggle and Clear history', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const MaterialApp(home: PushToTalkScreen()),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.text('Auto-Speak Translation'), findsOneWidget);
    expect(find.text('Clear'), findsOneWidget);

    await tester.ensureVisible(find.text('Clear'));
    await tester.tap(find.text('Clear'));
    await tester.pumpAndSettle();
    expect(find.text('Clear'), findsNothing);
  });

  testWidgets(
    'SplashScreen opens demo mode when the backend never responds',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      SplashScreen.healthCheckOverride = () async => false;
      SplashScreen.demoFallbackTimeout = const Duration(seconds: 4);
      addTearDown(() {
        SplashScreen.healthCheckOverride = null;
        SplashScreen.demoFallbackTimeout = const Duration(seconds: 15);
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: const VoxeraApp(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 5));
      await tester.pump(const Duration(seconds: 1));

      // The deck is reachable even with no backend, so the bundled demo runs.
      expect(
        find.text('Everything you say lands here', skipOffstage: false),
        findsOneWidget,
      );
    },
  );
}
