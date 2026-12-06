// MAIN: creates the services and state, starts the app, and refreshes
// usage whenever the app comes back to the front. Nothing else.

import 'package:flutter/material.dart';

import 'navigation.dart';
import 'screens/home_shell.dart';
import 'screens/onboarding_screen.dart';
import 'services/background_service.dart';
import 'services/blocker_service.dart';
import 'services/notification_service.dart';
import 'services/storage_service.dart';
import 'services/usage_service.dart';
import 'state/app_state.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  appState = AppState(
    usage: AndroidUsageService(),
    storage: PrefsStorageService(),
    notifications: LocalNotificationService(),
    background: WorkmanagerBackgroundService(),
    blocker: AndroidBlockerService(),
  );
  // Only the saved settings are loaded before the first screen, so the
  // app opens quickly. Usage is read right after (see _start below).
  await appState.loadSaved();

  runApp(const SudoqApp());
}

class SudoqApp extends StatefulWidget {
  const SudoqApp({super.key});

  @override
  State<SudoqApp> createState() => _SudoqAppState();
}

class _SudoqAppState extends State<SudoqApp> {
  late final AppLifecycleListener _lifecycle;

  // Decided once at launch; onboarding moves on to the main screen itself.
  late final Widget _firstScreen = appState.onboarded
      ? const HomeShell()
      : const OnboardingScreen();

  @override
  void initState() {
    super.initState();
    // Coming back from Android settings or another app: check again.
    _lifecycle = AppLifecycleListener(onResume: refreshAndShowEvents);
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  Future<void> _start() async {
    // suDOq may have been opened by the blocker, to show the puzzle.
    final blockedApp = await appState.takePendingGate();
    final events = await appState.start(onTap: handleNotificationTap);
    if (blockedApp != null) {
      showGate(blockedApp);
    } else {
      showEvents(events);
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Rebuilt when the state changes, so the theme setting applies at once.
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) => MaterialApp(
        title: 'suDOq',
        navigatorKey: navigatorKey,
        scaffoldMessengerKey: messengerKey,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        themeMode: themeModeFrom(appState.themeMode),
        home: _firstScreen,
      ),
    );
  }
}
