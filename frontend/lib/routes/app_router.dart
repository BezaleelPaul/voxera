import 'package:go_router/go_router.dart';

import '../screens/splash_screen.dart';
import '../screens/onboarding_screen.dart';
import '../screens/language_selection_screen.dart';
import '../screens/profile_setup_screen.dart';
import '../screens/create_room_screen.dart';
import '../screens/deck/deck_screen.dart';
import '../screens/join_room_screen.dart';
import '../screens/live_conversation_screen.dart';
import '../screens/push_to_talk_screen.dart';
import '../screens/aac_board_screen.dart';
import '../screens/alternative_access_screen.dart';
import '../screens/sign_language_screen.dart';
import '../screens/accessibility_settings_screen.dart';
import '../screens/user_profile_screen.dart';
import '../screens/dialect_lab_screen.dart';
import '../screens/offline_phrasebook_screen.dart';
import '../screens/bharat_tracks_screen.dart';

final appRouter = GoRouter(
  initialLocation: const bool.fromEnvironment('VOXERA_DEMO_MODE')
      ? '/bharat-tracks'
      : '/',
  routes: [
    GoRoute(path: '/', builder: (context, state) => const SplashScreen()),
    GoRoute(
      path: '/onboarding',
      builder: (context, state) => const OnboardingScreen(),
    ),
    GoRoute(
      path: '/language',
      builder: (context, state) => const LanguageSelectionScreen(),
    ),
    GoRoute(
      path: '/profile-setup',
      builder: (context, state) => const ProfileSetupScreen(),
    ),
    GoRoute(
      path: '/dashboard',
      builder: (context, state) => const DeckScreen(),
    ),
    GoRoute(
      path: '/create-room',
      builder: (context, state) => const CreateRoomScreen(),
    ),
    GoRoute(
      path: '/join-room',
      builder: (context, state) => const JoinRoomScreen(),
    ),
    GoRoute(
      path: '/conversation',
      builder: (context, state) => const LiveConversationScreen(),
    ),
    GoRoute(
      path: '/push-to-talk',
      builder: (context, state) => const PushToTalkScreen(),
    ),
    GoRoute(
      path: '/aac-board',
      builder: (context, state) => const AACBoardScreen(),
    ),
    GoRoute(
      path: '/alternative-access',
      builder: (context, state) => const AlternativeAccessScreen(),
    ),
    GoRoute(
      path: '/sign-language',
      builder: (context, state) => const SignLanguageScreen(),
    ),
    GoRoute(
      path: '/accessibility',
      builder: (context, state) => const AccessibilitySettingsScreen(),
    ),
    GoRoute(
      path: '/profile',
      builder: (context, state) => const UserProfileScreen(),
    ),
    GoRoute(
      path: '/dialect-lab',
      builder: (context, state) => const DialectLabScreen(),
    ),
    GoRoute(
      path: '/phrasebook',
      builder: (context, state) => const OfflinePhrasebookScreen(),
    ),
    GoRoute(
      path: '/bharat-tracks',
      builder: (context, state) => const BharatTracksScreen(),
    ),
  ],
);
