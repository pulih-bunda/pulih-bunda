import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/app_lock.dart';
import 'core/notifications.dart';
import 'core/secure_storage.dart';
import 'core/supabase_config.dart';
import 'features/auth/auth_provider.dart';
import 'features/auth/auth_screens.dart';
import 'features/content/content_provider.dart';
import 'features/husband/husband_shell.dart';
import 'features/ibu/ibu_shell.dart';
import 'features/immunization/immunization_provider.dart';
import 'features/mood/mood_provider.dart';
import 'features/profile/app_lock_screen.dart';
import 'features/sync/sync_service.dart';
import 'shared/theme/pb_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  await Supabase.initialize(
    url: SupabaseConfig.url,
    publishableKey: SupabaseConfig.publishableKey,
    authOptions: FlutterAuthClientOptions(localStorage: SecureLocalStorage()),
  );
  await AppLock.instance.load();
  unawaited(AppNotifications.init().catchError((_) {}));

  final auth = AuthProvider();
  unawaited(auth.init());

  runApp(PulihBundaApp(auth: auth));
}

class PulihBundaApp extends StatefulWidget {
  const PulihBundaApp({super.key, required this.auth});
  final AuthProvider auth;

  @override
  State<PulihBundaApp> createState() => _PulihBundaAppState();
}

class _PulihBundaAppState extends State<PulihBundaApp> with WidgetsBindingObserver {
  final _navKey = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    AppLock.instance.addListener(_onLockChanged);
  }

  @override
  void dispose() {
    AppLock.instance.removeListener(_onLockChanged);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _onLockChanged() {
    if (AppLock.instance.locked) {
      _navKey.currentState?.popUntil((r) => r.isFirst);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      AppLock.instance.lock();
    } else if (state == AppLifecycleState.resumed) {
      if (SyncService.instance.hasSession) unawaited(SyncService.instance.sync());
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: widget.auth),
        ChangeNotifierProvider(create: (_) => ImmunizationProvider()),
        ChangeNotifierProvider(create: (_) => MoodProvider()),
        ChangeNotifierProvider(create: (_) => ContentProvider()),
        ChangeNotifierProvider.value(value: AppLock.instance),
        ChangeNotifierProvider.value(value: SyncService.instance),
      ],
      child: MaterialApp(
        navigatorKey: _navKey,
        title: 'PulihBunda',
        debugShowCheckedModeBanner: false,
        theme: buildPbTheme(),
        home: Consumer2<AuthProvider, AppLock>(
          builder: (context, auth, lock, _) {
            if (auth.recoveringPassword) return const ResetPasswordScreen();
            if (!auth.loggedIn) return const RoleScreen();
            if (lock.locked) return const LockScreen();
            if (auth.needsBabyProfile) return const BabyProfileScreen();
            return auth.role == UserRole.ibu ? const IbuShell() : const HusbandShell();
          },
        ),
      ),
    );
  }
}
