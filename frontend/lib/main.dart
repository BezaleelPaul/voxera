import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:toastification/toastification.dart';
import 'core/theme/app_theme.dart';
import 'providers/profile_provider.dart';
import 'routes/app_router.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  await LiquidGlassWidgets.initialize();

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: const VoxeraApp(),
    ),
  );
}

class VoxeraApp extends ConsumerWidget {
  const VoxeraApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider);

    return ToastificationWrapper(
      child: LiquidGlassWidgets.wrap(
        adaptiveQuality: true,
        respectSystemAccessibility: true,
        brightnessResolver: Theme.maybeBrightnessOf,
        theme: profile.highContrast
            ? const GlassThemeData.minimal()
            : const GlassThemeData.ios27(),
        child: MaterialApp.router(
          title: 'VOXERA',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme(
            highContrast: profile.highContrast,
            textScale: profile.textScale,
          ),
          darkTheme: AppTheme.darkTheme(
            highContrast: profile.highContrast,
            textScale: profile.textScale,
          ),
          themeMode: profile.highContrast ? ThemeMode.dark : ThemeMode.system,
          routerConfig: appRouter,
          builder: (context, child) {
            final mediaQuery = MediaQuery.of(context);
            return MediaQuery(
              data: mediaQuery.copyWith(
                textScaler: TextScaler.linear(profile.textScale),
              ),
              child: child ?? const SizedBox.shrink(),
            );
          },
        ),
      ),
    );
  }
}
